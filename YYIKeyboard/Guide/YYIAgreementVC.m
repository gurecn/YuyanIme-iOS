//
//  YYIAgreementVC.m
//  YYIKeyboard
//
//

#import "YYIAgreementVC.h"
#import "UIColor+YYIColor.h"
#import "YYIAboutUsVC.h"
#import "YYINavViewController.h"
@interface YYIAgreementVC ()<UITextViewDelegate>
@property (weak, nonatomic) IBOutlet UITextView *textView;

@end

@implementation YYIAgreementVC

- (void)viewDidLoad {
    [super viewDidLoad];
    
    NSMutableParagraphStyle  * style = [[NSMutableParagraphStyle alloc]init];
    style.maximumLineHeight = 20;
    style.minimumLineHeight = 20;
    style.lineSpacing = 0;
    NSMutableAttributedString *contentStrng = [[NSMutableAttributedString alloc] initWithString:@"感谢您使用本输入法！我们非常重视用户的隐私和个人信息保护，本输入法谨遵循必要、最小化权限，只为输入而存在，纯净、安全、更高效。输入法仅使用剪贴板（剪贴板功能）、设备运动与方向（屏幕方向变更）、媒体音控制（按键音效）、振动（按键振动）权限，不获取网络、存储、位置、辅助功能等其他权限，完全离线不上传云端，输入数据不采集、不记录，不访问任何个人、终端、位置、存储等信息。如您同意我们的声明和以上权限，请点击“同意并继续”并开始使用我们的产品及服务，点击即表示您已阅读并同意《隐私政策》。若点击“不同意”，则相关服务不可使用。\n" attributes:@{NSFontAttributeName:[UIFont fontWithName:@"PingFangSC-Regular" size:14],NSForegroundColorAttributeName:[UIColor yyi_detailColor],NSParagraphStyleAttributeName:style}];
    
    [self addLinkFor:contentStrng link:@"yyi://privacy" target:@"《隐私政策》"];



    _textView.backgroundColor = [UIColor yyi_cardBackgroundColor];
    _textView.linkTextAttributes = @{NSForegroundColorAttributeName: [UIColor yyi_linkColor],
                                  NSUnderlineColorAttributeName: [UIColor clearColor],
                                  NSUnderlineStyleAttributeName: @(NSUnderlinePatternSolid)};
    
    _textView.attributedText = contentStrng;
    _textView.delegate = self;
    
}


- (IBAction)shouldExit {
    exit(0);
}
- (IBAction)agreeToTheAgreement {
    if (_complete) {
        _complete();
    }
}
- (void)addLinkFor:(NSMutableAttributedString *)contentStrng link:(NSString *)link target:(NSString *)target {
    NSString *scanString = [contentStrng string];
    NSRange range = [scanString rangeOfString:target options:NSBackwardsSearch];
    
    if (range.location != NSNotFound) {
        [contentStrng addAttribute:NSLinkAttributeName
                      value:link
                      range:range];
    }
}
#pragma mark - delegate
- (BOOL)textView:(UITextView *)textView shouldInteractWithURL:(NSURL *)URL inRange:(NSRange)characterRange interaction:(UITextItemInteraction)interaction {
    if ([URL.scheme isEqualToString:@"yyi"]) {
        YYIPrivacyPolicyVC *vc = [YYIPrivacyPolicyVC new];
        if (self.navigationController) {
            [self.navigationController pushViewController:vc animated:YES];
        } else {
            YYINavViewController *nav = [[YYINavViewController alloc] initWithRootViewController:vc];
            nav.modalPresentationStyle = UIModalPresentationFullScreen;
            [self presentViewController:nav animated:YES completion:nil];
        }
        return NO;
    }
    // 交给 Safari 打开：连接由浏览器进程发起，本 App 不会触发国区的「允许使用无线数据」弹窗
    [[UIApplication sharedApplication] openURL:URL options:@{} completionHandler:nil];
    return NO;
}
@end
