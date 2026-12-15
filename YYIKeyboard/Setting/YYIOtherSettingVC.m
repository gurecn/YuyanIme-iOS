//
//  YYIOtherSettingVC.m
//  YYIKeyboard
//

#import "YYIOtherSettingVC.h"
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
    return 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIPrivacySettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"privacyCell" forIndexPath:indexPath];
    [cell configureWithTitle:@"隐私模式"
                      detail:[YYIPrivacyManager detailForMode:[YYIPrivacyManager mode]]
              showsCheckmark:NO];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [self.navigationController pushViewController:[YYIPrivacySettingVC new] animated:YES];
}

@end
