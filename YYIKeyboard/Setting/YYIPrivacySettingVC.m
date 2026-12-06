//
//  YYIPrivacySettingVC.m
//  YYIKeyboard
//

#import "YYIPrivacySettingVC.h"
#import "YYIPrivacyManager.h"
#import "UIColor+YYIColor.h"

@interface YYIPrivacySettingCell ()
@property (nonatomic, strong) UILabel *titleTextLabel;
@property (nonatomic, strong) UILabel *detailLabel;
@end

@implementation YYIPrivacySettingCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        _titleTextLabel = [[UILabel alloc] init];
        _titleTextLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _titleTextLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
        _titleTextLabel.textColor = [UIColor yyi_colorWithHexString:@"#131415"];
        [self.contentView addSubview:_titleTextLabel];

        _detailLabel = [[UILabel alloc] init];
        _detailLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _detailLabel.font = [UIFont systemFontOfSize:12];
        _detailLabel.textColor = [UIColor yyi_colorWithHexString:@"#888888"];
        _detailLabel.numberOfLines = 0;
        [self.contentView addSubview:_detailLabel];

        [NSLayoutConstraint activateConstraints:@[
            [_titleTextLabel.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:12],
            [_titleTextLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [_titleTextLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.contentView.trailingAnchor constant:-16],
            [_detailLabel.topAnchor constraintEqualToAnchor:_titleTextLabel.bottomAnchor constant:4],
            [_detailLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [_detailLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.contentView.trailingAnchor constant:-16],
            [_detailLabel.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-12],
        ]];
    }
    return self;
}

- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail showsCheckmark:(BOOL)showsCheckmark {
    self.titleTextLabel.text = title;
    self.detailLabel.text = detail;
    self.accessoryType = showsCheckmark ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryDisclosureIndicator;
}

@end

@interface YYIPrivacySettingVC ()<UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation YYIPrivacySettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"隐私模式";
    self.view.backgroundColor = [UIColor yyi_colorWithHexString:@"#F5F5F5"];

    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    _tableView.translatesAutoresizingMaskIntoConstraints = NO;
    _tableView.backgroundColor = [UIColor clearColor];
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
    YYIPrivacyMode mode = (YYIPrivacyMode)indexPath.row;
    [cell configureWithTitle:[YYIPrivacyManager titleForMode:mode]
                      detail:[YYIPrivacyManager detailForMode:mode]
              showsCheckmark:[YYIPrivacyManager mode] == mode];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    YYIPrivacyMode mode = (YYIPrivacyMode)indexPath.row;
    [YYIPrivacyManager applyMode:mode];
    [tableView reloadData];
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return @"用户词库在键盘扩展的沙盒内，切换隐私/无痕后会在键盘下次启动时清除。";
}

@end
