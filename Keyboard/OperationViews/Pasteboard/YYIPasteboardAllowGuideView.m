//
//  YYIPasteboardAllowGuideView.m
//  Keyboard
//
//

#import "YYIPasteboardAllowGuideView.h"
#import "UIColor+YYIColor.h"
#import "UIColor+YYIColorStandard.h"

static NSString *kYYIPasteboardAllowGuideCopyCycleKey = @"YYIPasteboardAllowGuideCopyCycle";
static NSInteger const kYYIPasteboardAllowGuideCycleLength = 3;
static NSInteger const kYYIPasteboardAllowGuideTag = 0x59594147;

@interface YYIPasteboardAllowGuideView ()
@property (nonatomic, copy) void (^settingsHandler)(void);
@end

@implementation YYIPasteboardAllowGuideView

+ (void)handlePasteboardCopyInView:(UIView *)hostView settingsHandler:(void (^)(void))settingsHandler {
    if (hostView == nil) {
        return;
    }
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self handlePasteboardCopyInView:hostView settingsHandler:settingsHandler];
        });
        return;
    }
    UIView *searchView = hostView.window ?: hostView;
    // 引导仍显示时，后续复制不推进计数
    if ([searchView viewWithTag:kYYIPasteboardAllowGuideTag]) {
        return;
    }

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSInteger cycle = [defaults integerForKey:kYYIPasteboardAllowGuideCopyCycleKey] + 1;
    if (cycle > kYYIPasteboardAllowGuideCycleLength) {
        cycle = 1;
    }
    [defaults setInteger:cycle forKey:kYYIPasteboardAllowGuideCopyCycleKey];
    if (cycle != 1) {
        return;
    }

    // 键盘扩展里禁用 UIAlertController，与删除确认一样自绘弹层
    YYIPasteboardAllowGuideView *mask = [[YYIPasteboardAllowGuideView alloc] initWithFrame:hostView.bounds];
    mask.tag = kYYIPasteboardAllowGuideTag;
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.35];
    mask.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    mask.settingsHandler = settingsHandler;

    UIView *card = [[UIView alloc] init];
    card.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#2C2C2E"];
    card.layer.cornerRadius = 10;
    card.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"开启始终允许粘贴";
    titleLabel.font = [UIFont boldSystemFontOfSize:16];
    titleLabel.textColor = [UIColor yyi_textColor];
    titleLabel.textAlignment = NSTextAlignmentCenter;
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *messageLabel = [[UILabel alloc] init];
    messageLabel.text = @"若不想每次粘贴都弹出「允许粘贴」提示，请将「从其他 App 粘贴」改为「允许」。";
    messageLabel.font = [UIFont systemFontOfSize:14];
    messageLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#666666" darkHexString:@"#A7A7AD"];
    messageLabel.textAlignment = NSTextAlignmentCenter;
    messageLabel.numberOfLines = 0;
    messageLabel.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *separator = [[UIView alloc] init];
    separator.backgroundColor = [UIColor yyi_colorWithLightColor:[UIColor colorWithWhite:0 alpha:0.1] darkColor:[UIColor colorWithWhite:1 alpha:0.15]];
    separator.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *cancelButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancelButton setTitle:@"暂不" forState:UIControlStateNormal];
    cancelButton.titleLabel.font = [UIFont systemFontOfSize:16];
    [cancelButton setTitleColor:[UIColor yyi_colorWithLightHexString:@"#666666" darkHexString:@"#A7A7AD"] forState:UIControlStateNormal];
    [cancelButton addTarget:mask action:@selector(cancelGuide:) forControlEvents:UIControlEventTouchUpInside];
    cancelButton.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *settingButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [settingButton setTitle:@"去设置" forState:UIControlStateNormal];
    settingButton.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [settingButton setTitleColor:[UIColor blue_1] forState:UIControlStateNormal];
    [settingButton addTarget:mask action:@selector(gotoSetting:) forControlEvents:UIControlEventTouchUpInside];
    settingButton.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *divider = [[UIView alloc] init];
    divider.backgroundColor = [UIColor yyi_colorWithLightColor:[UIColor colorWithWhite:0 alpha:0.1] darkColor:[UIColor colorWithWhite:1 alpha:0.15]];
    divider.translatesAutoresizingMaskIntoConstraints = NO;

    [card addSubview:titleLabel];
    [card addSubview:messageLabel];
    [card addSubview:separator];
    [card addSubview:cancelButton];
    [card addSubview:settingButton];
    [card addSubview:divider];
    [mask addSubview:card];
    [hostView addSubview:mask];

    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:mask.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:mask.centerYAnchor],
        [card.widthAnchor constraintEqualToConstant:280],
        [card.widthAnchor constraintLessThanOrEqualToAnchor:mask.widthAnchor constant:-32],

        [titleLabel.topAnchor constraintEqualToAnchor:card.topAnchor constant:20],
        [titleLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],
        [titleLabel.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],

        [messageLabel.topAnchor constraintEqualToAnchor:titleLabel.bottomAnchor constant:10],
        [messageLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],
        [messageLabel.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],

        [separator.topAnchor constraintEqualToAnchor:messageLabel.bottomAnchor constant:16],
        [separator.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [separator.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [separator.heightAnchor constraintEqualToConstant:0.5],

        [cancelButton.topAnchor constraintEqualToAnchor:separator.bottomAnchor],
        [cancelButton.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [cancelButton.heightAnchor constraintEqualToConstant:44],
        [cancelButton.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],

        [settingButton.topAnchor constraintEqualToAnchor:separator.bottomAnchor],
        [settingButton.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [settingButton.heightAnchor constraintEqualToConstant:44],
        [settingButton.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [settingButton.widthAnchor constraintEqualToAnchor:cancelButton.widthAnchor],

        [divider.topAnchor constraintEqualToAnchor:separator.bottomAnchor],
        [divider.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [divider.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [divider.widthAnchor constraintEqualToConstant:0.5],

        [cancelButton.trailingAnchor constraintEqualToAnchor:divider.leadingAnchor],
        [settingButton.leadingAnchor constraintEqualToAnchor:divider.trailingAnchor],
    ]];
}

+ (void)handleSilentPasteboardReadInView:(UIView *)hostView {
    if (hostView == nil) {
        return;
    }
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self handleSilentPasteboardReadInView:hostView];
        });
        return;
    }
    // 读取瞬间返回：已开启「始终允许」或本次未触发系统询问，重置循环并收起可能残留的引导
    [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:kYYIPasteboardAllowGuideCopyCycleKey];
    UIView *searchView = hostView.window ?: hostView;
    [[searchView viewWithTag:kYYIPasteboardAllowGuideTag] removeFromSuperview];
}

- (void)cancelGuide:(UIButton *)sender {
    [self removeFromSuperview];
}

- (void)gotoSetting:(UIButton *)sender {
    void (^handler)(void) = self.settingsHandler;
    [self removeFromSuperview];
    if (handler) {
        handler();
    }
}

@end
