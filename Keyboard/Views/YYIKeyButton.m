//
//  YYIButtonContainerView.m
//  Keyboard
//
//

#import "YYIKeyButton.h"
#import "YYISymbolsModel.h"
#import "UIColor+YYIColor.h"
#import "YYITimerManager.h"
#import "YYIKeyboardFeedbackManager.h"
#import "YYIInputView.h"

@interface YYIEdgeCursorMover : NSObject
@property (nonatomic, assign, readonly) NSInteger dir;
@property (nonatomic, assign, readonly) BOOL running;
@property (nonatomic, copy) void(^onMove)(NSInteger dir);
- (void)updateX:(CGFloat)x width:(CGFloat)width;
- (void)cancel;
@end

@implementation YYIEdgeCursorMover {
    NSInteger _generation;
    NSTimeInterval _interval;
}

- (void)updateX:(CGFloat)x width:(CGFloat)width {
    if (width <= 0) {
        [self cancel];
        return;
    }
    CGFloat enterZone = MAX(width * 0.14, 44.0);
    CGFloat exitZone = MAX(width * 0.24, 80.0);
    BOOL inLeft = (_dir == -1) ? (x <= exitZone) : (x <= enterZone);
    BOOL inRight = (_dir == 1) ? (x >= width - exitZone) : (x >= width - enterZone);
    NSInteger newDir = inLeft ? -1 : (inRight ? 1 : 0);
    if (newDir == 0) {
        if (_dir != 0) {
            [self cancel];
        }
        return;
    }
    if (newDir == _dir) {
        return;
    }
    [self cancel];
    _dir = newDir;
    _interval = 0.070;
    [self scheduleAfter:0.120];
}

- (void)scheduleAfter:(NSTimeInterval)delay {
    NSInteger gen = _generation;
    __weak typeof(self) wSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        __strong typeof(wSelf) self = wSelf;
        if (!self || self->_dir == 0 || self->_generation != gen) {
            return;
        }
        [self tick];
    });
}

- (void)tick {
    if (_dir == 0) {
        return;
    }
    _running = YES;
    if (self.onMove) {
        self.onMove(_dir);
    }
    _interval = MAX(_interval - 0.005, 0.035);
    [self scheduleAfter:_interval];
}

- (void)cancel {
    _generation += 1;
    _dir = 0;
    _running = NO;
    _interval = 0;
}

@end

static const CGFloat kSpaceCursorTouchSlop = 10.0;

@interface YYIKeyButton (){
    BOOL _isLongPress;
    CGPoint _touchBeginPoint;
    SEL _action;
    BOOL _isUpSwipe;
    NSInteger _longPressSelectedIndex;
    CGPoint _longPressStartPoint;

    BOOL _spaceCursorActive;
    CGPoint _spaceCursorBeginPoint;
    CGFloat _spaceCursorLastStepX;
    CGFloat _spaceCursorAnchorX;
    YYIEdgeCursorMover *_spaceCursorMover;

    UIView *_bubbleView;
    UILongPressGestureRecognizer *_longPressGesture;
}
@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, weak) id target;
@property (nonatomic, strong) UILabel *subTitleLabel;
@property (nonatomic, strong) UILabel *mnemonicLabel;

@end

NSString *kDeleteTimer = @"kDeleteTimer";
@implementation YYIKeyButton

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    if (_isLongPress || _isUpSwipe) {
        return;
    }

    if (highlighted) {
        if (_model.highlightedImageName) {
            UIImage *image = [[UIImage imageNamed:_model.highlightedImageName] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            [self setImage:image forState:UIControlStateNormal];
            self.tintColor = [UIColor yyi_textColor];
        }

        BOOL isCharacter = _model.displayType == YYIKeyButtonTypeCharacter;
        self.backgroundColor = isCharacter ? [self characterHighlightedColor] : [self actionHighlightedColor];
        [self applyShadowColor:[UIColor yyi_colorWithLightColor:[UIColor yyi_colorWithHexString:isCharacter ? @"#8B98AA" : @"#B1B6C8"] darkColor:[UIColor clearColor]]];
        self.gradientLayer.hidden = YES;
        [self setTitleColor:[UIColor yyi_textColor] forState:UIControlStateNormal];
    } else {
        if (_model.imageName) {
            UIImage *image = [[UIImage imageNamed:_model.imageName] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            [self setImage:image forState:UIControlStateNormal];
            self.tintColor = self.displayType == YYIKeyButtonTypeSend ? [UIColor whiteColor] : [UIColor yyi_textColor];
        }
        if (self.displayType == YYIKeyButtonTypeSend) {
            self.gradientLayer.hidden = NO;
            [self applyShadowColor:self.sendShadowColor];
            [self setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        } else {
            BOOL isCharacter = _model.displayType == YYIKeyButtonTypeCharacter;
            self.backgroundColor = isCharacter ? [self characterBackgroundColor] : [self actionBackgroundColor];
            [self applyShadowColor:isCharacter ? [self characterShadowColor] : [self actionShadowColor]];
            [self setTitleColor:[UIColor yyi_textColor] forState:UIControlStateNormal];
        }
    }

}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection] && !self.isHighlighted) {
            [self setDisplayType:_displayType];
        }
    }
}

- (UIColor *)characterBackgroundColor {
    return [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#46464A"];
}

- (UIColor *)actionBackgroundColor {
    return [UIColor yyi_colorWithLightHexString:@"#B4B6BA" darkHexString:@"#2E2E30"];
}

- (UIColor *)characterHighlightedColor {
    return [UIColor yyi_colorWithLightHexString:@"#A9B1C1" darkHexString:@"#5C5C60"];
}

- (UIColor *)actionHighlightedColor {
    return [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#48484A"];
}

- (UIColor *)characterShadowColor {
    return [UIColor yyi_colorWithLightColor:[UIColor yyi_colorWithHexString:@"#B1B6C8"] darkColor:[UIColor clearColor]];
}

- (UIColor *)actionShadowColor {
    return [UIColor yyi_colorWithLightColor:[UIColor yyi_colorWithHexString:@"#888888"] darkColor:[UIColor clearColor]];
}

- (UIColor *)sendShadowColor {
    return [UIColor yyi_colorWithLightColor:[UIColor yyi_colorWithHexString:@"#4376DD"] darkColor:[UIColor clearColor]];
}

- (void)applyShadowColor:(UIColor *)color {
    if (@available(iOS 13.0, *)) {
        color = [color resolvedColorWithTraitCollection:self.traitCollection];
    }
    self.layer.shadowColor = color.CGColor;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _subTitleLabel.frame = CGRectMake(0, 0, CGRectGetWidth(self.bounds), 12);
    if (_mnemonicLabel && !_mnemonicLabel.hidden) {
        _mnemonicLabel.frame = CGRectMake(0, CGRectGetHeight(self.bounds) - 13, CGRectGetWidth(self.bounds), 11);
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.gradientLayer.frame = self.bounds;
    [CATransaction commit];
}

- (void)dealloc {
    [[YYITimerManager sharedInstance] cancelTimerWithName:kDeleteTimer];
}

#pragma mark - Actions

- (void)addTarget:(id)target action:(SEL)action forControlEvents:(UIControlEvents)controlEvents {
    if (controlEvents == UIControlEventTouchUpInside) {
        self.target = target;
        _action = action;
    }
    [super addTarget:target action:action forControlEvents:controlEvents];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)longPress {
    if (_spaceCursorActive) {
        return;
    }
    if ([longPress.view isKindOfClass:[YYIKeyButton class]]) {
        YYISymbolsModel *model = ((YYIKeyButton *)(longPress.view)).model;
        if (!model || (model.keyAction != YYIKeyActionDelete && model.chars.length == 0)) {
            return;
        }
        if (model.keyAction == YYIKeyActionDelete) {
            [self handleLongDelete:longPress];
        } else {
            switch (longPress.state) {
                case UIGestureRecognizerStateBegan: {
                    _isLongPress = YES;
                    _longPressSelectedIndex = 0;
                    [self setHighlighted:YES];
                    if ([self.delegate respondsToSelector:@selector(showBubbleWithContent:fromSourceView:type:)]) {
                        NSArray *contents = [model.chars componentsSeparatedByString:@","];

                        if (model.charsAligment == -1) {
                            _longPressSelectedIndex = 0;
                        } else if (model.charsAligment == 1) {
                            _longPressSelectedIndex = contents.count - 1;
                        } else {
                            _longPressSelectedIndex = contents.count / 2;
                        }
                        _bubbleView = [self.delegate showLongpressBubbleWithContent:contents fromSourceView:self index:_longPressSelectedIndex];
                    }
                    _longPressStartPoint = [longPress locationInView:self];

                }
                case UIGestureRecognizerStateChanged:
                    if (!CGPointEqualToPoint(_longPressStartPoint, [longPress locationInView:self])) {
                        if ([self.delegate respondsToSelector:@selector(bubbleViewSelectAtPotion:fromSourceView:)]) {
                            _longPressSelectedIndex = [self.delegate bubbleViewSelectAtPotion:[longPress locationInView:self] fromSourceView:self];
                        }
                    }
                    break;

                default:
                    _isLongPress = NO;
                    if (_longPressSelectedIndex >= 0 && !_bubbleView.hidden) {
                        if (self.gestureComplete) {
                            NSArray *chars = [model.chars componentsSeparatedByString:@","];
                            if (_longPressSelectedIndex < chars.count) {
                                self.gestureComplete(chars[_longPressSelectedIndex]);
                            }
                        }
                    }
                    [self setHighlighted:NO];
                    if ([self.delegate respondsToSelector:@selector(hideBubble)]) {
                        [self.delegate hideBubble];
                    }
                    break;
            }

        }
    }
}

- (void)handleLongDelete:(UILongPressGestureRecognizer *)longPress {
    switch (longPress.state) {
        case UIGestureRecognizerStateBegan: {
            _isLongPress = YES;
            [self setHighlighted:YES];
            [[YYITimerManager sharedInstance] scheduledTimerWithName:kDeleteTimer timeInterval:0.05 queue:dispatch_get_main_queue() repeats:YES action:^{
                [self startDel];
            }];
        }
        case UIGestureRecognizerStateChanged:
            break;

        default:
            [[YYITimerManager sharedInstance] cancelTimerWithName:kDeleteTimer];
            _isLongPress = NO;
            [self setHighlighted:NO];
            break;
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesBegan:touches withEvent:event];
    [[NSNotificationCenter defaultCenter] postNotificationName:YYIKeyboardKeyTouchBeganNotification object:nil];
    YYIKeySoundEffect effect = YYIKeySoundEffectStandard;
    if (_model.keyAction == YYIKeyActionSpace) {
        effect = YYIKeySoundEffectSpace;
    } else if (_model.keyAction == YYIKeyActionDelete) {
        effect = YYIKeySoundEffectDelete;
    } else if (_model.keyAction == YYIKeyActionSend) {
        effect = YYIKeySoundEffectReturn;
    }
    [[YYIKeyboardFeedbackManager share] playEffect:effect];
    _isUpSwipe = NO;
    UITouch *touch = [touches anyObject];
    if (_model.keyAction == YYIKeyActionSpace) {
        _spaceCursorActive = NO;
        [_spaceCursorMover cancel];
        _spaceCursorBeginPoint = [self spaceCursorLocation:touch];
        _spaceCursorLastStepX = _spaceCursorBeginPoint.x;
        _spaceCursorAnchorX = _spaceCursorBeginPoint.x;
    }
    if (_model.keyAction == YYIKeyActionCharacter) {
        _touchBeginPoint = [touch locationInView:self];
        if (_showTapBubble && [self.delegate respondsToSelector:@selector(showBubbleWithContent:fromSourceView:type:)]) {
            NSString *content = [self titleForState:UIControlStateNormal] ? : @"";
            [self.delegate showBubbleWithContent:@[content] fromSourceView:self type:YYIBubbleTypeTap];
        }
    }

}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesMoved:touches withEvent:event];
    UITouch *touch = [touches anyObject];
    if (_model.keyAction == YYIKeyActionSpace && self.spaceSwipeMoveCursor) {
        CGPoint location = [self spaceCursorLocation:touch];
        if (_spaceCursorActive) {
            [self updateSpaceCursorAtX:location.x];
            return;
        }
        if (!_isUpSwipe) {
            CGFloat dx = location.x - _spaceCursorBeginPoint.x;
            CGFloat dy = location.y - _spaceCursorBeginPoint.y;
            if (fabs(dx) >= kSpaceCursorTouchSlop && fabs(dx) * 1.5 >= fabs(dy)) {
                [self beginSpaceCursor];
                [self updateSpaceCursorAtX:location.x];
                return;
            }
        }
    }
    if (_model.subSymbol.length > 0) {
        CGPoint point = [touch locationInView:self];
        if (point.y < 0 && point.y < _touchBeginPoint.y) {
            _isUpSwipe = YES;
            if ([self.delegate respondsToSelector:@selector(showBubbleWithContent:fromSourceView:type:)]) {
                [self.delegate showBubbleWithContent:@[_model.subSymbol ? : @""] fromSourceView:self type:YYIBubbleTypeSwipeUp];
            }


        }
    }

}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_model.keyAction == YYIKeyActionSpace) {
        BOOL swiped = _spaceCursorActive;
        [_spaceCursorMover cancel];
        _spaceCursorActive = NO;
        if (swiped) {
            if ([self.delegate respondsToSelector:@selector(hideBubble)]) {
                [self.delegate hideBubble];
            }
            [self cancelTrackingWithEvent:event];
            [self setHighlighted:NO];
            return;
        }
    }
    if ([self.delegate respondsToSelector:@selector(hideBubble)]) {
        [self.delegate hideBubble];
    }

    if (_isUpSwipe) {
        if (self.gestureComplete) {
            self.gestureComplete(_model.subSymbol);
        }
        _isUpSwipe = NO;
    } else {
        [super touchesEnded:touches withEvent:event];
    }

    [self setHighlighted:NO];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_model.keyAction == YYIKeyActionSpace) {
        [_spaceCursorMover cancel];
        _spaceCursorActive = NO;
    }
    [super touchesCancelled:touches withEvent:event];
}

#pragma mark - 空格键移动光标

- (YYIEdgeCursorMover *)spaceCursorMover {
    if (!_spaceCursorMover) {
        _spaceCursorMover = [[YYIEdgeCursorMover alloc] init];
        __weak typeof(self) wSelf = self;
        _spaceCursorMover.onMove = ^(NSInteger dir) {
            __strong typeof(wSelf) self = wSelf;
            if (!self) {
                return;
            }
            self->_spaceCursorLastStepX = self->_spaceCursorAnchorX;
            if (self.spaceCursorMoveHandler) {
                self.spaceCursorMoveHandler(dir);
            }
        };
    }
    return _spaceCursorMover;
}

- (UIView *)spaceCursorReferenceView {
    if (self.window) {
        return self.window;
    }
    if (self.superview) {
        return self.superview;
    }
    return self;
}

- (CGPoint)spaceCursorLocation:(UITouch *)touch {
    return [touch locationInView:[self spaceCursorReferenceView]];
}

- (void)beginSpaceCursor {
    _spaceCursorActive = YES;
    _isLongPress = NO;
    for (UIGestureRecognizer *recognizer in self.gestureRecognizers) {
        if (recognizer == _longPressGesture) {
            BOOL shouldEnable = _longPressGesture.enabled;
            _longPressGesture.enabled = NO;
            _longPressGesture.enabled = shouldEnable;
        } else if ([recognizer isKindOfClass:[UILongPressGestureRecognizer class]]) {
            recognizer.enabled = NO;
            recognizer.enabled = YES;
        }
    }
    if ([self.delegate respondsToSelector:@selector(hideBubble)]) {
        [self.delegate hideBubble];
    }
    [self setHighlighted:NO];
}

- (void)updateSpaceCursorAtX:(CGFloat)x {
    _spaceCursorAnchorX = x;
    CGFloat width = CGRectGetWidth([self spaceCursorReferenceView].bounds);
    BOOL wasOnEdge = self.spaceCursorMover.dir != 0;
    [self.spaceCursorMover updateX:x width:width];
    if (wasOnEdge && self.spaceCursorMover.dir == 0) {
        _spaceCursorLastStepX = x;
    }
    if (!self.spaceCursorMover.running) {
        [self handleSpaceCursorAtX:x];
    }
}

- (void)handleSpaceCursorAtX:(CGFloat)x {
    CGFloat speed = self.spaceSwipeCursorSpeed;
    if (speed <= 0) {
        return;
    }
    CGFloat step = x - _spaceCursorLastStepX;
    if (fabs(step) < speed) {
        return;
    }
    NSInteger dir = step < 0 ? -1 : 1;
    _spaceCursorLastStepX = x;
    if (self.spaceCursorMoveHandler) {
        self.spaceCursorMoveHandler(dir);
    }
}

- (void)startDel {
    if (_action && [_target respondsToSelector:_action]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        NSInteger numberOfArguments = [[_target methodSignatureForSelector:_action] numberOfArguments];
        // 自带两个参数 self 和 _cmd
        if (numberOfArguments == 3) {
            [_target performSelector:_action withObject:self];
        } else if (numberOfArguments == 2) {
            [_target performSelector:_action];
        }
#pragma clang diagnostic pop

    }
}

#pragma mark - UIs
- (void)setupUI {
    self.backgroundColor = [self characterBackgroundColor];
    [self.layer insertSublayer:self.gradientLayer atIndex:0];
    [self bringSubviewToFront:self.imageView];
    self.layer.cornerRadius = 6;
    self.titleLabel.adjustsFontSizeToFitWidth = YES;
    self.titleLabel.minimumScaleFactor = 0.5f;

    self.layer.shadowOffset = CGSizeMake(0, 1);
    self.layer.shadowRadius = 0;
    self.layer.shadowOpacity = 0.9;
    [self setTitleColor:[UIColor yyi_textColor] forState:UIControlStateNormal];
    self.titleLabel.font = [UIFont systemFontOfSize:18];

    [self addSubview:self.subTitleLabel];
    _longPressTimeout = 400;
    _longPressGesture = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    _longPressGesture.minimumPressDuration = 0.4;
    _longPressGesture.enabled = NO;
    [self addGestureRecognizer:_longPressGesture];
    // 加上之后会有丢键的问题
    //self.exclusiveTouch = YES;
}

#pragma mark - setter && getter
- (void)setLongPressTimeout:(NSInteger)longPressTimeout {
    NSInteger clamped = MIN(MAX(longPressTimeout, 100), 700);
    _longPressTimeout = clamped;
    _longPressGesture.minimumPressDuration = clamped / 1000.0;
}

- (void)setModel:(YYISymbolsModel *)model {
    _model = model;
    [_spaceCursorMover cancel];
    _spaceCursorActive = NO;
    if (model.imageName.length > 0) {
        UIImage *image = [[UIImage imageNamed:model.imageName] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        [self setImage:image forState:UIControlStateNormal];
        [self setTitle:nil forState:UIControlStateNormal];
        self.tintColor = model.displayType == YYIKeyButtonTypeSend ? [UIColor whiteColor] : [UIColor yyi_textColor];
    } else {
        NSRange range = [model.symbol rangeOfString:@"/"];
        NSDictionary *lowercasedAttributes = @{NSFontAttributeName:[UIFont systemFontOfSize:18], NSForegroundColorAttributeName:[UIColor yyi_textColor]};
        NSDictionary *uppercasedAttributes = @{NSFontAttributeName:[UIFont systemFontOfSize:12], NSForegroundColorAttributeName:[UIColor yyi_colorWithLightHexString:@"#5D5D5D" darkHexString:@"#A7A7AD"]};

        if (model.keyAction == YYIKeyActionToEn && range.location != NSNotFound) {

            NSMutableAttributedString *string = [[NSMutableAttributedString alloc] initWithString:model.symbol];
            [string setAttributes:lowercasedAttributes range:NSMakeRange(0, range.location)];
            [string setAttributes:uppercasedAttributes range:NSMakeRange(range.location, string.length - range.location)];
            [self setAttributedTitle:string forState:UIControlStateNormal];

        } else if (model.keyAction == YYIKeyActionToZh && range.location != NSNotFound) {

            NSMutableAttributedString *string = [[NSMutableAttributedString alloc] initWithString:model.symbol];
            [string setAttributes:uppercasedAttributes range:NSMakeRange(0, range.location + 1)];
            [string setAttributes:lowercasedAttributes range:NSMakeRange(range.location + 1, string.length - range.location - 1)];
            [self setAttributedTitle:string forState:UIControlStateNormal];

        } else {

            NSString *title = model.symbol;
            if (model.isFullWidth && ![title hasPrefix:@" "]) {
                title = [@" " stringByAppendingString:title];
            }

            [self setTitle:title forState:UIControlStateNormal];
            [self setImage:nil forState:UIControlStateNormal];
        }
    }
    self.displayType = model.displayType;
    if (_model.fontSize > 0) {
        [self.titleLabel setFont:[UIFont systemFontOfSize:_model.fontSize]];
    } else {
        [self.titleLabel setFont:[UIFont systemFontOfSize:20]];
    }



    _longPressGesture.enabled = model.chars.length > 0 || model.keyAction == YYIKeyActionDelete;

    self.subTitleLabel.text = _model.subSymbol;
    self.mnemonicLabel.text = _model.mnemonic;
    self.mnemonicLabel.hidden = _model.mnemonic.length == 0;
    [self setNeedsLayout];
}

- (void)setDisplayType:(YYIKeyButtonDisplayType)displayType {
    _displayType = displayType;

    self.gradientLayer.hidden = displayType != YYIKeyButtonTypeSend;
    switch (displayType) {
        case YYIKeyButtonTypeSend:
        {
            [self applyShadowColor:self.sendShadowColor];
            [self setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
            break;
        }
        case YYIKeyButtonTypeAction: {
            self.backgroundColor = [self actionBackgroundColor];
            [self applyShadowColor:self.actionShadowColor];
            [self setTitleColor:[UIColor yyi_textColor] forState:UIControlStateNormal];
            break;
        }
        default:
        {
            self.backgroundColor = [self characterBackgroundColor];
            [self applyShadowColor:self.characterShadowColor];
            [self setTitleColor:[UIColor yyi_textColor] forState:UIControlStateNormal];
            break;
        }
    }
}

- (UILabel *)subTitleLabel {
    if (!_subTitleLabel) {
        _subTitleLabel = [[UILabel alloc] init];
        _subTitleLabel.font = [UIFont systemFontOfSize:9];
        _subTitleLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#999999" darkHexString:@"#8E8E93"];
        _subTitleLabel.textAlignment = NSTextAlignmentCenter;
    }
    return _subTitleLabel;
}

- (UILabel *)mnemonicLabel {
    if (!_mnemonicLabel) {
        _mnemonicLabel = [[UILabel alloc] init];
        _mnemonicLabel.font = [UIFont systemFontOfSize:8];
        _mnemonicLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#999999" darkHexString:@"#8E8E93"];
        _mnemonicLabel.textAlignment = NSTextAlignmentCenter;
        _mnemonicLabel.adjustsFontSizeToFitWidth = YES;
        _mnemonicLabel.minimumScaleFactor = 0.5;
        _mnemonicLabel.hidden = YES;
        [self addSubview:_mnemonicLabel];
    }
    return _mnemonicLabel;
}

- (CAGradientLayer *)gradientLayer {
    if (!_gradientLayer) {
        _gradientLayer = [CAGradientLayer layer];
        _gradientLayer.startPoint = CGPointMake(0.5, 0);
        _gradientLayer.endPoint = CGPointMake(0.5, 1);
        _gradientLayer.colors = @[(id)[UIColor yyi_colorWithHexString:@"#2891FF"].CGColor, (id)[UIColor yyi_colorWithHexString:@"#2869FF"].CGColor];
        _gradientLayer.cornerRadius = 6;
    }
    return _gradientLayer;
}

@end
