//
//  YYIOtherSettingVC.m
//  YYIKeyboard
//

#import "YYIOtherSettingVC.h"
#import "YYIExportUserDataVC.h"
#import "YYIImportUserDataVC.h"
#import "YYIPrivacySettingVC.h"
#import "YYIPrivacyManager.h"
#import "UIColor+YYIColor.h"

@interface YYIOtherSettingVC ()<UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation YYIOtherSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"其他";
    self.view.backgroundColor = [UIColor yyi_pageBackgroundColor];

    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _tableView.translatesAutoresizingMaskIntoConstraints = NO;
    _tableView.backgroundColor = [UIColor yyi_pageBackgroundColor];
    _tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    _tableView.contentInset = UIEdgeInsetsMake(10, 0, 0, 0);
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.rowHeight = UITableViewAutomaticDimension;
    _tableView.estimatedRowHeight = 72;
    [_tableView registerClass:[YYIPrivacySettingCell class] forCellReuseIdentifier:@"privacyCell"];
    [self.view addSubview:_tableView];

    [NSLayoutConstraint activateConstraints:@[
        [_tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_tableView reloadData];
}

#pragma mark - UITableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return 3;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIPrivacySettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"privacyCell" forIndexPath:indexPath];
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if (indexPath.row == 0) {
        [cell configureWithTitle:@"隐私模式"
                          detail:[YYIPrivacyManager detailForMode:[YYIPrivacyManager mode]]
                  showsCheckmark:NO];
    } else if (indexPath.row == 1) {
        [cell configureWithTitle:@"导出用户数据"
                          detail:@"按模块导出设置、剪贴板历史等，系统词库与 opencc 不打包"
                  showsCheckmark:NO];
    } else {
        [cell configureWithTitle:@"导入用户数据"
                          detail:@"从备份 zip 恢复设置、剪贴板历史等，可选模块与合并 / 覆盖"
                  showsCheckmark:NO];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    UIViewController *vc;
    if (indexPath.row == 0) {
        vc = [YYIPrivacySettingVC new];
    } else if (indexPath.row == 1) {
        vc = [YYIExportUserDataVC new];
    } else {
        vc = [YYIImportUserDataVC new];
    }
    [self.navigationController pushViewController:vc animated:YES];
}

@end
