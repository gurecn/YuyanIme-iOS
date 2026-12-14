//
//  YYIInputViewToolBar.m
//  Keyboard
//
//

#import "YYIInputViewToolBar.h"
#import "UIColor+YYIColor.h"
#import "UIColor+YYIColorStandard.h"

@interface YYIInputViewToolBar ()
@property (nonatomic, strong) CAShapeLayer *bottomLineLayer;
@property (weak, nonatomic) IBOutlet UIButton *settingButton;
@property (weak, nonatomic) IBOutlet UIButton *emojiButton;
@property (weak, nonatomic) IBOutlet UIButton *hideButton;
@property (weak, nonatomic) IBOutlet UIView *separatorView;


@end

@implementation YYIInputViewToolBar
- (void)setupUI {
    [super setupUI];
    [self.layer addSublayer:self.bottomLineLayer];
    _separatorView.backgroundColor = [UIColor yyi_dividingLineColor];
    _hideButton.tintColor = [UIColor yyi_textColor];
    [_hideButton setImage:[[UIImage imageNamed:@"ic_menu_hide_keyboard"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];

    [self updateColors];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self updateColors];
        }
    }
}

- (void)updateColors {
    _separatorView.backgroundColor = [UIColor yyi_dividingLineColor];
    _bottomLineLayer.strokeColor = [UIColor yyi_dividingLineColor].CGColor;
    _hideButton.tintColor = [UIColor yyi_textColor];
    [self updateSettingButtonImage];
    [self updateEmojiButton];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(0, CGRectGetHeight(self.bounds))];
    [path addLineToPoint:CGPointMake(CGRectGetMidX(_settingButton.frame) - 4, CGRectGetHeight(self.bounds))];
    [path addLineToPoint:CGPointMake(CGRectGetMidX(_settingButton.frame), CGRectGetHeight(self.bounds) - 4)];
    [path addLineToPoint:CGPointMake(CGRectGetMidX(_settingButton.frame) + 4, CGRectGetHeight(self.bounds))];
    [path addLineToPoint:CGPointMake(CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds))];
    self.bottomLineLayer.path = path.CGPath;
}
- (IBAction)showSetting {
    if (self.shouldDoAction) {
        self.shouldDoAction(YYIKeyboardOperationSetting);
    }
    [self layoutSubviews];
}

- (IBAction)showEmoji {
    if (self.shouldDoAction) {
        self.shouldDoAction(YYIKeyboardOperationEmoji);
    }
}

- (IBAction)dismissKeyboard {
    if (self.shouldDoAction) {
        self.shouldDoAction(YYIKeyboardOperationDismissKeyboard);
    }
}
- (IBAction)handleLongTap:(UILongPressGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan) {
        [self dismissKeyboard];
    }
}
#pragma mark - setter && getter
- (void)setCurrentOpertion:(YYIKeyboardOperation)currentOpertion {
    _currentOpertion = currentOpertion;
 
    _bottomLineLayer.hidden = currentOpertion != YYIKeyboardOperationSetting;
    _settingButton.selected = currentOpertion == YYIKeyboardOperationSetting;
    [self updateSettingButtonImage];
    
    _emojiButton.selected = currentOpertion == YYIKeyboardOperationEmoji;
    [self updateEmojiButton];
}

- (void)updateSettingButtonImage {
    if (_settingButton.selected) {
        [_settingButton setImage:[[UIImage imageNamed:@"ic_menu_yuyan_active"] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal] forState:UIControlStateNormal];
    } else {
        [_settingButton setImage:[[UIImage imageNamed:@"ic_menu_yuyan_normal"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
        _settingButton.tintColor = [UIColor yyi_textColor];
    }
}

- (void)updateEmojiButton {
    _emojiButton.backgroundColor = _emojiButton.selected ? [UIColor yyi_grayColor] : [UIColor clearColor];
    UIImage *emojiImage = [[UIImage imageNamed:@"ic_menu_emoji"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [_emojiButton setImage:emojiImage forState:UIControlStateNormal];
    _emojiButton.tintColor = _emojiButton.selected ? [UIColor blue_1] : [UIColor yyi_colorWithLightHexString:@"#5D5D5D" darkHexString:@"#A7A7AD"];
}

- (CAShapeLayer *)bottomLineLayer {
    if (!_bottomLineLayer) {
        _bottomLineLayer = [CAShapeLayer layer];
        _bottomLineLayer.lineWidth = 0.5;
        _bottomLineLayer.strokeColor = [UIColor yyi_dividingLineColor].CGColor;
        _bottomLineLayer.fillColor = [UIColor clearColor].CGColor;
        _bottomLineLayer.hidden = YES;
    }
    return _bottomLineLayer;
}

@end
