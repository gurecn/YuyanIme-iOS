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

@interface YYIKeyButton (){
    BOOL _isLongPress;
    CGPoint _touchBeginPoint;
    SEL _action;
    BOOL _isUpSwipe;
    NSInteger _longPressSelectedIndex;
    CGPoint _longPressStartPoint;

    UIView *_bubbleView;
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
    if ([longPress.view isKindOfClass:[YYIKeyButton class]]) {
        YYISymbolsModel *model = ((YYIKeyButton *)(longPress.view)).model;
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
    [[YYIKeyboardFeedbackManager share] play];
    _isUpSwipe = NO;
    if (_model.keyAction == YYIKeyActionCharacter) {
        _touchBeginPoint = [[touches anyObject] locationInView:self];
        if (_showTapBubble && [self.delegate respondsToSelector:@selector(showBubbleWithContent:fromSourceView:type:)]) {
            NSString *content = [self titleForState:UIControlStateNormal] ? : @"";
            [self.delegate showBubbleWithContent:@[content] fromSourceView:self type:YYIBubbleTypeTap];
        }
    }

}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesMoved:touches withEvent:event];
    if (_model.subSymbol.length > 0) {
        CGPoint point = [[touches anyObject] locationInView:self];
        if (point.y < 0 && point.y < _touchBeginPoint.y) {
            _isUpSwipe = YES;
            if ([self.delegate respondsToSelector:@selector(showBubbleWithContent:fromSourceView:type:)]) {
                [self.delegate showBubbleWithContent:@[_model.subSymbol ? : @""] fromSourceView:self type:YYIBubbleTypeSwipeUp];
            }


        }
    }

}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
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
    // 加上之后会有丢键的问题
    //self.exclusiveTouch = YES;
}

#pragma mark - setter && getter
- (void)setModel:(YYISymbolsModel *)model {
    _model = model;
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



    if (model.chars.length > 0 || model.keyAction == YYIKeyActionDelete) {
        UILongPressGestureRecognizer *longpress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        [self addGestureRecognizer:longpress];
    }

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
