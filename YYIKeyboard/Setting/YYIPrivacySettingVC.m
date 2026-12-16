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
@property (nonatomic, strong) UIView *separator;
@end

@implementation YYIPrivacySettingCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor yyi_cardBackgroundColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.tintColor = [UIColor yyi_accentColor];

        _titleTextLabel = [[UILabel alloc] init];
        _titleTextLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _titleTextLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
        _titleTextLabel.textColor = [UIColor yyi_textColor];
        [self.contentView addSubview:_titleTextLabel];

        _detailLabel = [[UILabel alloc] init];
        _detailLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _detailLabel.font = [UIFont systemFontOfSize:12];
        _detailLabel.textColor = [UIColor yyi_detailColor];
        _detailLabel.numberOfLines = 0;
        [self.contentView addSubview:_detailLabel];

        _separator = [[UIView alloc] init];
        _separator.translatesAutoresizingMaskIntoConstraints = NO;
        _separator.backgroundColor = [UIColor yyi_separatorColor];
        [self.contentView addSubview:_separator];

        [NSLayoutConstraint activateConstraints:@[
            [_titleTextLabel.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:12],
            [_titleTextLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [_titleTextLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.contentView.trailingAnchor constant:-16],
            [_detailLabel.topAnchor constraintEqualToAnchor:_titleTextLabel.bottomAnchor constant:4],
            [_detailLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [_detailLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.contentView.trailingAnchor constant:-16],
            [_detailLabel.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-12],
            [_separator.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [_separator.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],
            [_separator.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor],
            [_separator.heightAnchor constraintEqualToConstant:0.5],
        ]];
    }
    return self;
}

- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail showsCheckmark:(BOOL)showsCheckmark {
    [self configureWithTitle:title
                      detail:detail
               accessoryType:showsCheckmark ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryDisclosureIndicator];
}

- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail accessoryType:(UITableViewCellAccessoryType)accessoryType {
    self.titleTextLabel.text = title;
    self.detailLabel.text = detail;
    self.accessoryType = accessoryType;
}

@end

@interface YYIPrivacySettingVC ()<UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation YYIPrivacySettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"隐私模式";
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

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    UILabel *label = [[UILabel alloc] init];
    label.numberOfLines = 0;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor yyi_detailColor];
    label.text = [self footerText];

    UIView *view = [[UIView alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [view addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.topAnchor constraintEqualToAnchor:view.topAnchor constant:8],
        [label.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [label.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [label.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-8],
    ]];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    CGRect rect = [[self footerText] boundingRectWithSize:CGSizeMake(CGRectGetWidth(tableView.bounds) - 32, CGFLOAT_MAX)
                                                  options:NSStringDrawingUsesLineFragmentOrigin
                                               attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:13]}
                                                  context:nil];
    return ceil(CGRectGetHeight(rect)) + 16;
}

- (NSString *)footerText {
    return @"用户词库在键盘扩展的沙盒内，切换隐私/无痕后会在键盘下次启动时清除。";
}

@end
