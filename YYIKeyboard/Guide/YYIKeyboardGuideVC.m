//
//  YYIKeyboardGuideVC.m
//  Ultraman
//
//

#import "YYIKeyboardGuideVC.h"
#import "YYIGradientButton.h"
#import "UIColor+YYIColor.h"
#import "UIApplication+Navigation.h"
#import "YYIGroupFileManager.h"

typedef NS_ENUM (NSUInteger, YYIKeyboardGuideType) {
    YYIKeyboardGuideTypeIMEAdd,
    YYIKeyboardGuideTypeIMESelect
};



@interface YYIKeyboardGuideVC ()
@property (nonatomic, assign) YYIKeyboardGuideType type;
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UITextField *textField;
@property (nonatomic, strong) UIButton *cancelButton;
@property (nonatomic, strong) YYIGradientButton *settingButton;
@property (nonatomic, strong) UIImageView *indicatorImageView;
@end

static CGFloat kTextFieldHeight = 36.0f;
static NSString *KInputIdentifier = @"com.yuyan.pinyin.keyboard";
// 存在 App 自己的沙盒里，卸载即清空，所以这两个标记天然只描述"本次安装"
static NSString *KKeyboardMissingKey = @"YYIKeyboardMissingInThisInstall";
static NSString *KSettingOpenedKey = @"YYIKeyboardSettingOpenedInThisInstall";
@implementation YYIKeyboardGuideVC
+ (void)showGuideIfNeed {
    if (![self isYuyanIMEAdded]) {
        [YYIKeyboardGuideVC showIMEAdd];
        return;
    }
    if (![self isYuyanIMESelected]) {
        [YYIKeyboardGuideVC showIMESelect];
        return;
    }
    [YYIKeyboardGuideVC hide];
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = [UIColor yyi_guideBackgroundColor];
    [self.view addSubview:self.cancelButton];
    [self.view addSubview:self.titleLabel];
    [self.view addSubview:self.subtitleLabel];
    [self.view addSubview:self.imageView];
    [self.view addSubview:self.textField];
    [self.view addSubview:self.settingButton];

    if (_type == YYIKeyboardGuideTypeIMEAdd) {
        [self stepIMEAdd];
    } else {
        [self stepIMEAddSelect];
    }
    [self addNotitication];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (_type == YYIKeyboardGuideTypeIMESelect) {
        if (!self.textField.isFirstResponder) {
            [_textField becomeFirstResponder];
        }
    } else if (self.textField.isFirstResponder) {
        [self.textField resignFirstResponder];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.cancelButton.frame = CGRectMake(CGRectGetWidth(self.view.bounds) - 40, self.view.safeAreaInsets.top + 30, 30, 30);
    if (_type == YYIKeyboardGuideTypeIMEAdd) {
        CGFloat textHeight = [self.titleLabel sizeThatFits:CGSizeMake(CGRectGetWidth(self.view.bounds), CGFLOAT_MAX)].height;
        self.titleLabel.frame = CGRectMake(0, CGRectGetMaxY(self.cancelButton.frame), CGRectGetWidth(self.view.bounds), textHeight);
        self.subtitleLabel.frame = CGRectMake(0, CGRectGetMaxY(self.titleLabel.frame) + 16, CGRectGetWidth(self.view.bounds), 16);
        self.imageView.frame = CGRectMake(0, CGRectGetMaxY(self.subtitleLabel.frame) + 60, CGRectGetWidth(self.view.bounds), 256);
        self.settingButton.frame = CGRectMake(60, CGRectGetMaxY(self.imageView.frame) + 80, CGRectGetWidth(self.view.bounds) - 120, 44);
    } else {
        self.imageView.frame = CGRectMake((CGRectGetWidth(self.view.bounds) - 220)/2.0, CGRectGetMaxY(self.cancelButton.frame) + 30, 220, 220);
    }

    if (!self.textField.isFirstResponder) {
        self.textField.frame = CGRectMake(0, CGRectGetHeight(self.view.frame) - self.view.safeAreaInsets.bottom - kTextFieldHeight, CGRectGetWidth(self.view.frame), kTextFieldHeight);
    }
    self.textField.bounds = CGRectMake(1, 0, CGRectGetWidth(self.textField.frame) + 2, CGRectGetHeight(self.textField.frame));

}

- (void)dealloc {
    [self removeNotification];
    [self.indicatorImageView removeFromSuperview];
}

#pragma mark - UIs
- (void)updateContent:(YYIKeyboardGuideType)type {
    BOOL typeChanged = (_type != type);
    _type = type;
    if (_type == YYIKeyboardGuideTypeIMEAdd) {
        if (self.textField.isFirstResponder) {
            [self.textField resignFirstResponder];
        }
        if (typeChanged) {
            [self stepIMEAdd];
            self.imageView.frame = CGRectMake(38, CGRectGetMaxY(self.titleLabel.frame) + 30, CGRectGetWidth(self.view.bounds) -  38 * 2, CGRectGetHeight(self.view.bounds) - CGRectGetMaxY(self.titleLabel.frame) - self.view.safeAreaInsets.top - self.view.safeAreaInsets.bottom - 66);
        }
    } else {
        if (typeChanged) {
            [self stepIMEAddSelect];
            self.imageView.frame = CGRectMake((CGRectGetWidth(self.view.bounds) - 220)/2.0, CGRectGetMaxY(self.cancelButton.frame) + 30, 220, 220);
        }
        if (!self.textField.isFirstResponder) {
            [_textField becomeFirstResponder];
        }
    }
}

- (void)stepIMEAdd {
    NSMutableArray *array = [NSMutableArray array];
    for (NSInteger index = 2; index <= 4; index++) {
        [array addObject:[UIImage imageNamed:[NSString stringWithFormat:@"keyboard_guide_1_%td", index]]];
    }
    self.imageView.animationImages = array;
    self.imageView.animationDuration = 3;
    [self.imageView startAnimating];

    self.titleLabel.hidden = NO;
    self.subtitleLabel.hidden = NO;
    self.settingButton.hidden = NO;
    self.textField.hidden = YES;


}

- (void)stepIMEAddSelect {
    [self.imageView stopAnimating];
    self.imageView.animationImages = nil;
    self.imageView.image = [UIImage imageNamed:@"keyboard_guide_2"];

    self.titleLabel.hidden = YES;
    self.subtitleLabel.hidden = YES;
    self.settingButton.hidden = YES;
    self.textField.hidden = NO;

}

- (void)addIndicatorIfNeed:(CGRect)frame {
    UIWindow *lastWindow = self.view.window.windowScene.windows.lastObject;
    if (self.indicatorImageView.superview != lastWindow) {
        if (!_indicatorImageView) {
            NSString *imageName = @"keyboard_guide_tip";
            _indicatorImageView = [[UIImageView alloc] initWithFrame:[self frameWithMinY:CGRectGetMaxY(frame) - 140 - self.view.safeAreaInsets.bottom]];
            _indicatorImageView.image = [UIImage imageNamed:imageName];
            _indicatorImageView.contentMode = UIViewContentModeScaleAspectFit;
        }
        CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
        animation.fromValue = @0;
        animation.toValue = @20;
        animation.duration = 1;
        animation.repeatCount = MAXFLOAT;
        animation.autoreverses = YES;
        [_indicatorImageView.layer addAnimation:animation forKey:@"animation"];
        [lastWindow addSubview:_indicatorImageView];
    }
}

- (CGRect)frameWithMinY:(CGFloat)minY {
    return CGRectMake(self.view.safeAreaInsets.bottom > 0 ? 20 : 50, minY, 223, 81);
}

#pragma mark - events
- (void)openSetting {

    NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        // 用户主动去过设置了，回来后以系统列表为准，不再按卸载残留处理
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:KSettingOpenedKey];
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }

}

- (void)dismiss {
    [self dismissViewControllerAnimated:NO completion:nil];
}

#pragma mark - Notitification
- (void)addNotitication {
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(inputModeDidChange:)
                                                 name:UITextInputCurrentInputModeDidChangeNotification
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(keyboardWillShow:)
                                                 name:UIKeyboardWillShowNotification
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification
                                               object:nil];
}

- (void)removeNotification {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UITextInputCurrentInputModeDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillHideNotification object:nil];
}

- (void)keyboardWillShow:(NSNotification *)notification {
    CGRect beginFrame = [notification.userInfo[UIKeyboardFrameBeginUserInfoKey] CGRectValue];
    CGRect endFrame = [notification.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    NSTimeInterval duration = [notification.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    [self addIndicatorIfNeed:beginFrame];
    [UIView animateWithDuration:duration animations:^{
        self.textField.frame = CGRectMake(0, CGRectGetHeight(self.view.frame) - CGRectGetHeight(endFrame) - kTextFieldHeight, CGRectGetWidth(self.view.bounds), kTextFieldHeight);
        self.indicatorImageView.frame = [self frameWithMinY:CGRectGetMaxY(endFrame) - 140];
    }];
}

- (void)keyboardWillHide:(NSNotification *)notification {
    CGRect endFrame = [notification.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    NSTimeInterval duration = [notification.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    [UIView animateWithDuration:duration animations:^{
        self.textField.frame = CGRectMake(0, CGRectGetHeight(self.view.frame) - self.view.safeAreaInsets.bottom - kTextFieldHeight, CGRectGetWidth(self.view.frame), kTextFieldHeight);
        self.indicatorImageView.frame = [self frameWithMinY:CGRectGetMaxY(endFrame) - 140];
    } completion:^(BOOL finished) {
        [self.indicatorImageView removeFromSuperview];
    }];
}

/// 监听键盘切换
- (void)inputModeDidChange:(NSNotification *)notification {
    UITextInputMode *model = [self.view textInputMode];
    NSString *identifier = [model valueForKey:@"identifier"];
    if ([identifier isEqualToString:KInputIdentifier]) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

#pragma mark - setter && getter
- (UILabel *)titleLabel {
    if (!_titleLabel) {
        _titleLabel = [[UILabel alloc] init];
        _titleLabel.numberOfLines = 0;
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.text = @"添加语燕输入法";
        _titleLabel.font = [UIFont systemFontOfSize:25];
        _titleLabel.textColor = [UIColor yyi_textColor];
    }
    return _titleLabel;
}

- (UILabel *)subtitleLabel {
    if (!_subtitleLabel) {
        _subtitleLabel = [[UILabel alloc] init];
        _subtitleLabel.numberOfLines = 0;
        _subtitleLabel.textAlignment = NSTextAlignmentCenter;
        _subtitleLabel.text = @"设置 > 语燕输入法 > 键盘 > 开启";
        _subtitleLabel.font = [UIFont systemFontOfSize:16];
        _subtitleLabel.textColor = [UIColor yyi_detailColor];
    }
    return _subtitleLabel;

}

- (UIImageView *)imageView {
    if (!_imageView) {
        _imageView = [[UIImageView alloc] init];
        _imageView.contentMode = UIViewContentModeScaleAspectFit;

    }
    return _imageView;
}

- (UITextField *)textField {
    if (!_textField) {
        _textField = [[UITextField alloc] init];
        _textField.backgroundColor = [UIColor yyi_fieldBackgroundColor];
        _textField.layer.borderColor = [UIColor yyi_guideBorderColor].CGColor;
        _textField.layer.borderWidth = 1.0f;
        _textField.textColor = [UIColor yyi_textColor];
        _textField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"点击或长按小地球"
                                                                          attributes:@{NSForegroundColorAttributeName: [UIColor yyi_detailColor]}];
        _textField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 18, kTextFieldHeight)];
        _textField.rightView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 18, kTextFieldHeight)];
        _textField.leftViewMode = UITextFieldViewModeAlways;
        _textField.rightViewMode = UITextFieldViewModeAlways;
        _textField.keyboardType = UIKeyboardTypeASCIICapable;
    }
    return _textField;
}

- (UIButton *)cancelButton {
    if (!_cancelButton) {
        _cancelButton = [UIButton buttonWithType:UIButtonTypeCustom];
        UIImage *closeImage = [[UIImage imageNamed:@"ic_menu_close"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        [_cancelButton setImage:closeImage forState:UIControlStateNormal];
        _cancelButton.tintColor = [UIColor yyi_closeColor];
        [_cancelButton addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    }
    return _cancelButton;
}

- (YYIGradientButton *)settingButton {
    if (!_settingButton) {
        _settingButton = [YYIGradientButton buttonWithType:UIButtonTypeCustom];
        _settingButton.startColor = [UIColor yyi_colorWithHexString:@"#2869FF"];
        _settingButton.endColor = [UIColor yyi_colorWithHexString:@"#2891FF"];
        _settingButton.radius = 22;
        [_settingButton setTitle:@"去设置" forState:UIControlStateNormal];
        [_settingButton addTarget:self action:@selector(openSetting) forControlEvents:UIControlEventTouchUpInside];
    }
    return _settingButton;
}

#pragma mark - Helper
+ (BOOL)isYuyanIMEAdded {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSArray<UITextInputMode *> *inputModes = [UITextInputMode activeInputModes];
    // 连系统键盘都没返回，说明这次读到的不是真实列表，不能据此记下"键盘曾经缺失"
    if (inputModes.count == 0) {
        return YES;
    }
    BOOL inList = NO;
    for (UITextInputMode *inputMode in inputModes) {
        if ([[inputMode valueForKey:@"identifier"] isEqualToString:KInputIdentifier]) {
            inList = YES;
            break;
        }
    }
    if (!inList) {
        [defaults setBool:YES forKey:KKeyboardMissingKey];
        return NO;
    }
    // 卸载后系统会把上一次的键盘条目留在 activeInputModes 里，重装后看着"已添加"，其实扩展早没了。
    // 只有本次安装里它经历过"缺失→出现"、扩展真跑起来过、或用户已经去过一次设置页，才算用户自己加的。
    return [defaults boolForKey:KKeyboardMissingKey]
        || [self isKeyboardAliveSinceInstall]
        || [defaults boolForKey:KSettingOpenedKey];
}

+ (BOOL)isKeyboardAliveSinceInstall {
    NSDate *aliveTime = [YYIGroupFileManager keyboardAliveTime];
    NSDate *installTime = [self appInstallTime];
    return aliveTime && (!installTime || [aliveTime compare:installTime] != NSOrderedAscending);
}

/// App 卸载后沙盒被删除，重装时重建，Documents 的创建时间即本次安装时间
+ (NSDate *)appInstallTime {
    NSString *documents = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents"];
    return [[NSFileManager defaultManager] attributesOfItemAtPath:documents error:nil][NSFileCreationDate];
}

+ (BOOL)isYuyanIMESelected {
    UIWindow *keyWindow = [self keyWindow];
    // showGuideIfNeed 里 isYuyanIMEAdded 已先查过一次 activeInputModes，这里不再重复调用
    UITextInputMode *model = [keyWindow.rootViewController textInputMode];
    NSString *keyboardIdentifier = [model valueForKey:@"identifier"];
    return [keyboardIdentifier isEqualToString:KInputIdentifier];
}

+ (UIWindow *)keyWindow {
    UIWindow *window = nil;
    for (UIWindowScene *windowScene in [UIApplication sharedApplication].connectedScenes) {
        if (windowScene.activationState == UISceneActivationStateForegroundActive) {
            window = windowScene.windows.firstObject;
            break;
        }
    }
    [window becomeFirstResponder];
    return window;
}

+ (void)showIMEAdd {
    [self show:YYIKeyboardGuideTypeIMEAdd];
}

+ (void)showIMESelect {
    [self show:YYIKeyboardGuideTypeIMESelect];
}

+ (void)hide {
    UIViewController *topMostController = [UIApplication topMostViewController];
    if ([topMostController isKindOfClass:[YYIKeyboardGuideVC class]]) {
        [topMostController dismissViewControllerAnimated:NO completion:nil];
    }
}

+ (void)show:(YYIKeyboardGuideType)type {
    // 如果最上层是键盘引导页面，就直接更新视图内容
    UIViewController *topMostController = [UIApplication topMostViewController];
    if ([topMostController isKindOfClass:[YYIKeyboardGuideVC class]]) {
        YYIKeyboardGuideVC *vc = (YYIKeyboardGuideVC *)topMostController;
        [vc updateContent:type];
    } else {
        YYIKeyboardGuideVC *vc = [[YYIKeyboardGuideVC alloc] init];
        vc.type = type;
        vc.modalPresentationStyle = UIModalPresentationFullScreen;
        [topMostController presentViewController:vc animated:NO completion:nil];
    }
}

@end
