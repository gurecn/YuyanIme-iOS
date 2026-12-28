//
//  YYIOtherSettingVC.m
//  YYIKeyboard
//

#import "YYIOtherSettingVC.h"
#import "YYIExportUserDataVC.h"
#import "YYIImportUserDataVC.h"
#import "YYIPrivacySettingVC.h"
#import "YYIPrivacyManager.h"

@interface YYIOtherSettingVC ()
@property (nonatomic, strong) YYINavRowView *privacyRow;
@end

@implementation YYIOtherSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"其他";
    __weak typeof(self) weakSelf = self;

    YYINavRowView *fullAccessRow = [[YYINavRowView alloc] initWithTitle:@"开启「允许完全访问」"
                                                               subtitle:@"前往系统设置开启，剪贴板、常用语和更多设置才可使用"
                                                                  value:nil
                                                           showsChevron:YES
                                                                  onTap:^{
        NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
        if (url && [[UIApplication sharedApplication] canOpenURL:url]) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        }
    }];
    self.privacyRow = [[YYINavRowView alloc] initWithTitle:@"隐私模式"
                                                  subtitle:[YYIPrivacyManager detailForMode:[YYIPrivacyManager mode]]
                                                     value:nil
                                              showsChevron:YES
                                                     onTap:^{
        [weakSelf.navigationController pushViewController:[YYIPrivacySettingVC new] animated:YES];
    }];
    YYINavRowView *exportRow = [[YYINavRowView alloc] initWithTitle:@"导出用户数据"
                                                           subtitle:@"按模块导出设置、剪贴板历史等，系统词库与 opencc 不打包"
                                                              value:nil
                                                       showsChevron:YES
                                                              onTap:^{
        [weakSelf.navigationController pushViewController:[YYIExportUserDataVC new] animated:YES];
    }];
    YYINavRowView *importRow = [[YYINavRowView alloc] initWithTitle:@"导入用户数据"
                                                           subtitle:@"从备份 zip 恢复设置、剪贴板历史等，可选模块与合并 / 覆盖"
                                                              value:nil
                                                       showsChevron:YES
                                                              onTap:^{
        [weakSelf.navigationController pushViewController:[YYIImportUserDataVC new] animated:YES];
    }];

    [self addSectionTitle:@"隐私"];
    UIStackView *privacyCard = [self addCard];
    [self addRow:self.privacyRow toCard:privacyCard];
    [self addRow:fullAccessRow toCard:privacyCard];
    [self addFootnote:@"开启路径：设置 → 语燕输入法 → 键盘 → 允许完全访问。"];

    [self addSectionTitle:@"备份"];
    UIStackView *backupCard = [self addCard];
    [self addRow:exportRow toCard:backupCard];
    [self addRow:importRow toCard:backupCard];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // 从三档页返回时刷新摘要，保证显示当前档位
    self.privacyRow.subtitle = [YYIPrivacyManager detailForMode:[YYIPrivacyManager mode]];
}

@end
