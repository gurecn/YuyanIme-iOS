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
    [self configureWithTitle:title detail:detail accessoryType:accessoryType enabled:YES];
}

- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail accessoryType:(UITableViewCellAccessoryType)accessoryType enabled:(BOOL)enabled {
    self.titleTextLabel.text = title;
    self.detailLabel.text = detail;
    self.accessoryType = accessoryType;
    self.contentView.alpha = enabled ? 1.0 : 0.45;
    self.selectionStyle = enabled ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
}

@end

@interface YYIPrivacySettingVC ()
@property (nonatomic, strong) NSMutableArray<YYINavRowView *> *modeRows;
@end

@implementation YYIPrivacySettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"隐私模式";
    self.modeRows = [NSMutableArray array];
    __weak typeof(self) weakSelf = self;

    UIStackView *card = [self addCard];
    for (NSInteger i = YYIPrivacyModeNormal; i <= YYIPrivacyModeIncognito; i++) {
        YYIPrivacyMode mode = (YYIPrivacyMode)i;
        YYINavRowView *row = [[YYINavRowView alloc] initWithTitle:[YYIPrivacyManager titleForMode:mode]
                                                         subtitle:[YYIPrivacyManager detailForMode:mode]
                                                            value:nil
                                                     showsChevron:NO
                                                            onTap:^{
            [weakSelf chooseMode:mode];
        }];
        [self.modeRows addObject:row];
        [self addRow:row toCard:card];
    }
    [self refreshSelection];
    [self addFootnote:@"用户词库在键盘扩展的沙盒内，切换隐私/无痕后会在键盘下次启动时清除。"];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshSelection];
}

- (void)chooseMode:(YYIPrivacyMode)mode {
    if ([YYIPrivacyManager mode] == mode) {
        return;
    }
    [YYIPrivacyManager applyMode:mode];
    [self refreshSelection];
}

- (void)refreshSelection {
    YYIPrivacyMode current = [YYIPrivacyManager mode];
    for (NSInteger i = 0; i < (NSInteger)self.modeRows.count; i++) {
        YYINavRowView *row = self.modeRows[i];
        BOOL selected = (YYIPrivacyMode)i == current;
        row.value = selected ? @"✓" : nil;
        row.valueColor = selected ? [UIColor yyi_accentColor] : [UIColor yyi_detailColor];
    }
}

@end
