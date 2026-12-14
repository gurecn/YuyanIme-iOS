//
//  YYIKeyboardLayoutSettingVC.m
//  Keyboard
//
//

#import "YYIKeyboardLayoutSettingVC.h"
#import "YYIKeyboardLocalStorage.h"
#import "YYILocalStorageManager.h"
#import "UIColor+YYIColorStandard.h"
#import "UIColor+YYIColor.h"

static NSInteger const kYYILayoutItemBaseTag = 7100;
/// 每行四项，与「语燕」菜单面板（`YYIKeyboardSettingViewController` 按 `width/4` 分格）一致
static NSInteger const kYYILayoutColumns = 4;
static CGFloat const kYYILayoutGridTop = 70;
static CGFloat const kYYILayoutItemHeight = 64;
static CGFloat const kYYILayoutRowGap = 28;

/// 图标沿用 Android 键盘选择面板的同名共享图标（`ShareResources/AndroidIcons.xcassets`）
static NSString *YYILayoutIconName(YYIDefaultKeyboardType type) {
    switch (type) {
        case YYIDefaultKeyboardTypeNineZh:
            return @"selece_input_mode_py9";
        case YYIDefaultKeyboardTypeFullZh:
            return @"selece_input_mode_py26";
        case YYIDefaultKeyboardTypeDoublePinyin:
            return @"selece_input_mode_dpy26";
        case YYIDefaultKeyboardTypeLx17:
            return @"selece_input_mode_lx17";
        default:
            return @"selece_input_mode_stroke";
    }
}

@interface YYIKeyboardLayoutItemView : UIView
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *button;
@end

@implementation YYIKeyboardLayoutItemView

- (void)layoutSubviews {
    [super layoutSubviews];
    // 图框按资产固有尺寸给：iOS 的 UIImageView 不会自动缩放到槽位
    CGFloat side = self.iconView.image.size.width;
    self.iconView.frame = CGRectMake((CGRectGetWidth(self.bounds) - side) / 2, 0, side, side);
    self.titleLabel.frame = CGRectMake(0, CGRectGetHeight(self.bounds) - 15, CGRectGetWidth(self.bounds), 15);
    self.button.frame = self.bounds;
}

@end

@interface YYIKeyboardLayoutSettingVC ()

@property (nonatomic, strong) NSArray<NSDictionary *> *items;
@property (nonatomic, strong) NSArray<YYIKeyboardLayoutItemView *> *itemViews;
@property (weak, nonatomic) IBOutlet UIButton *backButton;
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;
@property (weak, nonatomic) IBOutlet UIView *headerView;
@property (weak, nonatomic) IBOutlet UIView *headerSeparatorView;

@end

@implementation YYIKeyboardLayoutSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    UIColor *backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    self.view.backgroundColor = backgroundColor;
    _headerView.backgroundColor = backgroundColor;
    _titleLabel.textColor = [UIColor yyi_textColor];
    _headerSeparatorView.backgroundColor = [UIColor yyi_dividingLineColor];
    UIImage *backImage = [[UIImage imageNamed:@"ic_menu_back"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [_backButton setImage:backImage forState:UIControlStateNormal];
    _backButton.tintColor = [UIColor yyi_textColor];
    [self setupItems];
}

// 键盘宽度要等容器定下来才知道，分列只能放在布局里
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat columnWidth = floor(CGRectGetWidth(self.view.bounds) / kYYILayoutColumns);
    for (NSInteger index = 0; index < self.itemViews.count; index++) {
        CGFloat x = (index % kYYILayoutColumns) * columnWidth;
        CGFloat y = kYYILayoutGridTop + (index / kYYILayoutColumns) * (kYYILayoutItemHeight + kYYILayoutRowGap);
        self.itemViews[index].frame = CGRectMake(x, y, columnWidth, kYYILayoutItemHeight);
    }
}

- (void)setupItems {
    YYIDefaultKeyboardType current = [YYIKeyboardLocalStorage share].keyboardType;
    YYIKBSettingModel *setting = [[YYILocalStorageManager share] inputSetting];
    self.items = @[
        @{@"title": @"拼音九键", @"type": @(YYIDefaultKeyboardTypeNineZh), @"operation": @(YYIKeyboardOperationToNineZh)},
        @{@"title": @"拼音全键", @"type": @(YYIDefaultKeyboardTypeFullZh), @"operation": @(YYIKeyboardOperationToFullZh)},
        @{@"title": [YYIKBSettingModel doublePinyinDisplayNameForSchema:setting.doublePinyinSchema], @"type": @(YYIDefaultKeyboardTypeDoublePinyin), @"operation": @(YYIKeyboardOperationToDoublePinyin)},
        @{@"title": @"乱序17", @"type": @(YYIDefaultKeyboardTypeLx17), @"operation": @(YYIKeyboardOperationToLx17)},
        @{@"title": @"笔画", @"type": @(YYIDefaultKeyboardTypeStroke), @"operation": @(YYIKeyboardOperationToStroke)},
    ];

    NSMutableArray<YYIKeyboardLayoutItemView *> *views = [NSMutableArray array];
    for (NSInteger index = 0; index < self.items.count; index++) {
        NSDictionary *item = self.items[index];
        YYIDefaultKeyboardType type = (YYIDefaultKeyboardType)[item[@"type"] integerValue];
        BOOL selected = type == current;

        YYIKeyboardLayoutItemView *container = [[YYIKeyboardLayoutItemView alloc] initWithFrame:CGRectMake(0, kYYILayoutGridTop, kYYILayoutItemHeight, kYYILayoutItemHeight)];
        container.backgroundColor = self.view.backgroundColor;

        // 模板渲染 + 着色表达选中，省掉 iOS 的 `_s` 位图变体
        UIImageView *icon = [[UIImageView alloc] init];
        icon.contentMode = UIViewContentModeScaleAspectFit;
        icon.image = [[UIImage imageNamed:YYILayoutIconName(type)] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        icon.tintColor = selected ? [UIColor blue_1] : [UIColor yyi_colorWithLightHexString:@"#5D5D5D" darkHexString:@"#A7A7AD"];
        container.iconView = icon;
        [container addSubview:icon];

        UILabel *titleLabel = [[UILabel alloc] init];
        titleLabel.text = item[@"title"];
        titleLabel.font = [UIFont systemFontOfSize:12];
        titleLabel.textAlignment = NSTextAlignmentCenter;
        titleLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#878787" darkHexString:@"#A7A7AD"];
        titleLabel.adjustsFontSizeToFitWidth = YES;
        titleLabel.minimumScaleFactor = 0.7;
        container.titleLabel = titleLabel;
        [container addSubview:titleLabel];

        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.tag = kYYILayoutItemBaseTag + index;
        [button addTarget:self action:@selector(selectKeyboard:) forControlEvents:UIControlEventTouchUpInside];
        container.button = button;
        [container addSubview:button];

        [self.view addSubview:container];
        [views addObject:container];
    }
    self.itemViews = views;
}

- (void)selectKeyboard:(UIButton *)sender {
    NSDictionary *item = self.items[sender.tag - kYYILayoutItemBaseTag];
    [self.delegate operationView:self shouldDoAction:(YYIKeyboardOperation)[item[@"operation"] integerValue]];
    [YYIKeyboardLocalStorage share].keyboardType = (YYIDefaultKeyboardType)[item[@"type"] integerValue];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
    });
}

- (CGFloat)topOffset {
    return kTopTipbarHeight;
}

- (IBAction)shouldBack {
    // 左上角返回统一回到输入键盘，不再退回设置面板
    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
}

@end
