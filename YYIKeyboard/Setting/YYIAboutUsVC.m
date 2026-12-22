//
//  YYIAboutUsVC.m
//  YYIKeyboard
//
//

#import "YYIAboutUsVC.h"
#import "UIColor+YYIColor.h"

static NSString *YYISourceCodeURL(void) {
    return @"https://github.com/gurecn/YuyanIme-iOS";
}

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

// 与仓库 LICENSE 保持一致
static NSString *YYILicenseText(void) {
    return @"Copyright (c) 2026, 王莹\n"
           "All rights reserved.\n\n"
           "Redistribution and use in source and binary forms, with or without\n"
           "modification, are permitted provided that the following conditions are\n"
           "met:\n\n"
           "  * Redistributions of source code must retain the above copyright\n"
           "    notice, this list of conditions and the following disclaimer.\n\n"
           "  * Redistributions in binary form must reproduce the above copyright\n"
           "    notice, this list of conditions and the following disclaimer in\n"
           "    the documentation and/or other materials provided with the\n"
           "    distribution.\n\n"
           "  * Neither the name of the copyright holder nor the names of its\n"
           "    contributors may be used to endorse or promote products derived\n"
           "    from this software without specific prior written permission.\n\n"
           "THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS\n"
           "\"AS IS\" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT\n"
           "LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR\n"
           "A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT\n"
           "HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,\n"
           "SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT\n"
           "LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,\n"
           "DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY\n"
           "THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT\n"
           "(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE\n"
           "OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.";
}

@interface YYILicenseVC : UIViewController
@end

@implementation YYIAboutUsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"关于";

    NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
    NSString *displayName = [infoDictionary objectForKey:@"CFBundleDisplayName"];
    NSString *version = [@"版本 " stringByAppendingString:[infoDictionary objectForKey:@"CFBundleShortVersionString"]];
    YYIAppHeaderView *header = [[YYIAppHeaderView alloc] initWithName:displayName version:version];
    [self addCustomView:header];

    __weak typeof(self) weakSelf = self;

    [self addSectionTitle:@"应用信息"];
    UIStackView *infoCard = [self addCard];
    [self addRow:[[YYINavRowView alloc] initWithTitle:@"隐私政策"
                                             subtitle:nil
                                                value:nil
                                         showsChevron:YES
                                                onTap:^{
        [weakSelf.navigationController pushViewController:[YYIPrivacyPolicyVC new] animated:YES];
    }] toCard:infoCard];
    [self addRow:[[YYINavRowView alloc] initWithTitle:@"去 App Store 评分"
                                             subtitle:nil
                                                value:nil
                                         showsChevron:YES
                                                onTap:^{
        [weakSelf gotoReview];
    }] toCard:infoCard];

    [self addSectionTitle:@"开源协议"];
    UIStackView *licenseCard = [self addCard];
    [self addRow:[[YYINavRowView alloc] initWithTitle:@"开源协议"
                                             subtitle:nil
                                                value:@"BSD-3-Clause"
                                         showsChevron:YES
                                                onTap:^{
        [weakSelf.navigationController pushViewController:[YYILicenseVC new] animated:YES];
    }] toCard:licenseCard];
    [self addRow:[[YYINavRowView alloc] initWithTitle:@"源代码"
                                             subtitle:nil
                                                value:@"GitHub"
                                         showsChevron:YES
                                                onTap:^{
        [weakSelf gotoSourceCode];
    }] toCard:licenseCard];

    [self addFootnote:@"应用基于 BSD-3 协议开源，可自由分发与修改，但需保留版权声明。"];
}

#pragma mark- actions
/// 跳转App Store
/// 只用 openURL 交给 App Store 打开：SKStoreReviewController 的原生评分面板由本进程发起 StoreKit 连接，
/// 会触发国区的「允许使用无线数据」弹窗，与「本应用不联网」的声明冲突。
- (void)gotoReview {
    NSString *appStoreID = @"6839591875";
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"itms-apps://itunes.apple.com/app/id%@?action=write-review", appStoreID]];
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

/// 源代码交给 Safari 打开：连接由浏览器进程发起，本 App 不会触发国区的「允许使用无线数据」弹窗
- (void)gotoSourceCode {
    [[UIApplication sharedApplication] openURL:[NSURL URLWithString:YYISourceCodeURL()] options:@{} completionHandler:nil];
}

@end

@implementation YYIPrivacyPolicyVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"隐私政策";
    self.view.backgroundColor = [UIColor yyi_pageBackgroundColor];

    if (self.navigationController.viewControllers.firstObject == self) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"关闭" style:UIBarButtonItemStylePlain target:self action:@selector(close)];
    }

    [self showPlainText:YYIPrivacyPolicyText() heading:@"语燕输入法隐私政策"];
}

- (void)showPlainText:(NSString *)text heading:(NSString *)heading {
    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.lineSpacing = 4;
    style.paragraphSpacing = 8;

    UITextView *textView = [UITextView new];
    textView.editable = NO;
    textView.alwaysBounceVertical = YES;
    textView.backgroundColor = [UIColor yyi_cardBackgroundColor];
    textView.textContainerInset = UIEdgeInsetsMake(16, 12, 24, 12);
    textView.translatesAutoresizingMaskIntoConstraints = NO;

    NSMutableAttributedString *attributedText = [[NSMutableAttributedString alloc] initWithString:text
                                                                                       attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName: [UIColor yyi_bodyColor],
        NSParagraphStyleAttributeName: style
    }];
    [attributedText addAttribute:NSFontAttributeName
                           value:[UIFont boldSystemFontOfSize:17]
                           range:[text rangeOfString:heading]];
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

@implementation YYILicenseVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"开源协议";
    self.view.backgroundColor = [UIColor yyi_pageBackgroundColor];

    if (self.navigationController.viewControllers.firstObject == self) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"关闭" style:UIBarButtonItemStylePlain target:self action:@selector(close)];
    }

    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.lineSpacing = 4;
    style.paragraphSpacing = 8;

    UITextView *textView = [UITextView new];
    textView.editable = NO;
    textView.alwaysBounceVertical = YES;
    textView.backgroundColor = [UIColor yyi_cardBackgroundColor];
    textView.textContainerInset = UIEdgeInsetsMake(16, 12, 24, 12);
    textView.translatesAutoresizingMaskIntoConstraints = NO;

    NSString *text = YYILicenseText();
    NSMutableAttributedString *attributedText = [[NSMutableAttributedString alloc] initWithString:text
                                                                                       attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:13],
        NSForegroundColorAttributeName: [UIColor yyi_bodyColor],
        NSParagraphStyleAttributeName: style
    }];
    // 协议正文没有标题行，补一段说明
    NSMutableAttributedString *content = [[NSMutableAttributedString alloc] initWithString:@"BSD-3-Clause\n\n"
                                                                               attributes:@{
        NSFontAttributeName: [UIFont boldSystemFontOfSize:16],
        NSForegroundColorAttributeName: [UIColor yyi_textColor],
        NSParagraphStyleAttributeName: style
    }];
    [content appendAttributedString:attributedText];
    textView.attributedText = content;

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
