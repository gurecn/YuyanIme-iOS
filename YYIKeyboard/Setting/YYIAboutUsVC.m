//
//  YYIAboutUsVC.m
//  YYIKeyboard
//
//

#import "YYIAboutUsVC.h"
#import "YYISettingCell.h"
#import "UIColor+YYIColor.h"
#import <StoreKit/StoreKit.h>

typedef NS_ENUM (NSUInteger, YYIAboutSettingType) {
    /// 隐私政策
    YYIAboutSettingTypePrivacy,
    /// App Store评分
    YYIAboutSettingTypeEvaluate
};

// 与 Android 端 privacypolicy.md 保持一致
static NSString *YYIPrivacyPolicyText(void) {
    return @"语燕输入法隐私政策\n\n"
           "更新日期：2026年8月29日\n\n"
           "欢迎使用语燕输入法（以下简称“本输入法”）。本输入法是一款移动端输入法软件，由王莹提供。我们深知用户隐私的重要性，并严格遵守最小、必要原则进行开发。\n\n"
           "本输入法不提供注册功能，无需登录即可使用全部功能。\n\n"
           "一、我们使用的系统能力及用途\n\n"
           "为确保输入法正常提供服务，语燕输入法仅在必要时使用以下系统能力。所有数据均仅在本地设备端使用，不会用于任何数据搜集或上传。\n\n"
           "1. 剪贴板\n"
           "用途：实现输入法的剪贴板功能（如复制、粘贴文本）。\n"
           "说明：iOS 系统下需在“设置 - 通用 - 键盘”中允许“完全访问”后才可读取剪贴板内容，您也可以随时关闭。\n\n"
           "2. 设备方向\n"
           "用途：判断设备的横屏或竖屏状态，从而自动切换对应的键盘布局模式。\n"
           "说明：仅用于界面适配，不涉及任何传感器数据记录。\n\n"
           "3. 键盘音效\n"
           "用途：实现键盘点击音效功能。\n"
           "说明：仅控制系统音量，不涉及音频录制或输出内容的分析。\n\n"
           "4. 振动\n"
           "用途：实现按键振动反馈。\n"
           "说明：仅触发系统振动，不涉及任何数据采集。\n\n"
           "二、我们的承诺\n\n"
           "语燕输入法不搜集、不上传、不分析用户的任何个人信息或输入内容。本应用不联网，也不申请网络权限，所有数据仅在本地设备处理，请您放心使用。\n\n"
           "三、权限管理\n\n"
           "以上系统能力均可在您的设备“设置”中手动关闭。关闭后仅会影响其对应的关联功能（如关闭“完全访问”后剪贴板功能将不可用），但语燕输入法不会因此停止提供服务，您仍可正常打字使用。\n\n"
           "本政策自发布之日起生效，后续如有更新将在此页面公布。";
}

@interface YYIAboutSettingModel : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) YYIAboutSettingType type;
+ (instancetype)modelWithName:(NSString *)name type:(YYIAboutSettingType)type;
@end

@interface YYIAboutUsVC ()<UITableViewDelegate, UITableViewDataSource>
@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet UILabel *displayNameLabel;
@property (weak, nonatomic) IBOutlet UILabel *versionLabel;
@property (strong, nonatomic) NSArray <YYIAboutSettingModel *> *dataArray;
@end

@implementation YYIAboutUsVC

- (void)viewDidLoad {
    [super viewDidLoad];

    self.navigationController.navigationBar.barTintColor = [UIColor whiteColor];
    self.title = @"关于";

    [self.tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYISettingCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"defaultCell"];
    self.tableView.tableFooterView = [UIView new];

    NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
    self.displayNameLabel.text = [infoDictionary objectForKey:@"CFBundleDisplayName"];
    self.versionLabel.text = [@"V" stringByAppendingString:[infoDictionary objectForKey:@"CFBundleShortVersionString"]];

    self.dataArray = @[
        [YYIAboutSettingModel modelWithName:@"隐私政策" type:YYIAboutSettingTypePrivacy],
        [YYIAboutSettingModel modelWithName:@"去App Store评分" type:YYIAboutSettingTypeEvaluate]
    ];
}

#pragma mark- UITableViewDelegate, UITableViewDataSource
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 8;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [UIView new];
    view.backgroundColor = [UIColor clearColor];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 54;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.dataArray.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIAboutSettingModel *model = self.dataArray[indexPath.row];
    YYISettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"defaultCell"];
    cell.titleLabel.text = model.name;
    cell.valueLabel.text = model.detail;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    YYIAboutSettingModel *model = self.dataArray[indexPath.row];
    switch (model.type) {
        case YYIAboutSettingTypePrivacy: {
            [self.navigationController pushViewController:[YYIPrivacyPolicyVC new] animated:YES];
            break;
        }
        case YYIAboutSettingTypeEvaluate: {
            [self gotoReview];
            break;
        }
    }
}

#pragma mark- actions
/// 跳转App Store
- (void)gotoReview {
    // StoreKit 2 的 AppStore.requestReview 只有 Swift 接口，ObjC 工程只能继续用这个已弃用 API
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    [SKStoreReviewController requestReviewInScene:self.view.window.windowScene];
#pragma clang diagnostic pop
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        //如果没有弹窗评论，就跳转到苹果商店
        if (self.view.window.windowScene.windows.count < 3) {
            NSString *appStoreID = @"6839591875";
            NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"itms-apps://itunes.apple.com/app/id%@?action=write-review", appStoreID]];
            [[UIApplication sharedApplication] openURL:url options:@{UIApplicationOpenURLOptionsSourceApplicationKey:@YES} completionHandler:nil];
        }
    });
}

@end

@implementation YYIAboutSettingModel
+ (instancetype)modelWithName:(NSString *)name type:(YYIAboutSettingType)type {
    YYIAboutSettingModel *model = [YYIAboutSettingModel new];
    model.name = name;
    model.detail = @"";
    model.type = type;
    return model;
}
@end

@implementation YYIPrivacyPolicyVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"隐私政策";
    self.view.backgroundColor = [UIColor whiteColor];

    if (self.navigationController.viewControllers.firstObject == self) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"关闭" style:UIBarButtonItemStylePlain target:self action:@selector(close)];
    }

    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.lineSpacing = 4;
    style.paragraphSpacing = 8;

    UITextView *textView = [UITextView new];
    textView.editable = NO;
    textView.alwaysBounceVertical = YES;
    textView.backgroundColor = [UIColor whiteColor];
    textView.textContainerInset = UIEdgeInsetsMake(16, 12, 24, 12);
    textView.translatesAutoresizingMaskIntoConstraints = NO;

    NSString *text = YYIPrivacyPolicyText();
    NSMutableAttributedString *attributedText = [[NSMutableAttributedString alloc] initWithString:text
                                                                                       attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName: [UIColor yyi_colorWithHexString:@"#333333"],
        NSParagraphStyleAttributeName: style
    }];
    [attributedText addAttribute:NSFontAttributeName
                           value:[UIFont boldSystemFontOfSize:17]
                           range:[text rangeOfString:@"语燕输入法隐私政策"]];
    textView.attributedText = attributedText;

    [self.view addSubview:textView];
    [NSLayoutConstraint activateConstraints:@[
        [textView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [textView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [textView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [textView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
