//
//  YYIInputViewToolBar.m
//  Keyboard
//
//

#import "YYIInputViewToolBar.h"
#import "UIColor+YYIColor.h"

@interface YYIInputViewToolBar ()
@property (nonatomic, strong) CAShapeLayer *bottomLineLayer;
@property (weak, nonatomic) IBOutlet UIButton *settingButton;
@property (weak, nonatomic) IBOutlet UIButton *emojiButton;


@end

@implementation YYIInputViewToolBar
- (void)setupUI {
    [super setupUI];
    [self.layer addSublayer:self.bottomLineLayer];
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
    [_settingButton setImage:[UIImage imageNamed:_settingButton.selected ? @"yyi_setting_s" : @"yyi_setting"] forState:UIControlStateNormal];
    
    _emojiButton.selected = currentOpertion == YYIKeyboardOperationEmoji;
    _emojiButton.backgroundColor = _emojiButton.selected ? [UIColor yyi_colorWithHexString:@"#F7F7F7"] : [UIColor clearColor];
    [_emojiButton setImage:[UIImage imageNamed:_emojiButton.selected ? @"yyi_emoji_s" : @"yyi_emoji"] forState:UIControlStateNormal];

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
