//
//  YYIInputSettingVC.m
//  YYIKeyboard
//
//


#import "YYIInputSettingVC.h"


#import "UIColor+YYIColor.h"
#import "YYIKBSettingModel.h"
#import "YYILocalStorageManager.h"

#import "YYISwitchSettingCell.h"
#import "YYISettingCell.h"

typedef NS_ENUM (NSUInteger, YYIInputSettingType) {
    /// 中文联想
    YYIInputSettingTypeChineseThink,
    /// 空格联想
    YYIInputSettingTypeSpaceThink,
    /// 自动首字母大写
    YYIInputSettingTypeAutoShift,
    /// 侯选词显示emoji
    YYIInputSettingTypeShowEmoji,
    /// 繁体输入
    YYIInputSettingTypeTraditional,
    /// 中英混输
    YYIInputSettingTypeCnEn,
    /// 中文联想显示时间
    YYIInputSettingTypeDate,


};

@interface YYIInputSettingModel : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) YYIInputSettingType type;
@property (nonatomic, assign) BOOL isOn;
+ (YYIInputSettingModel *)modelWithName:(NSString *)name type:(YYIInputSettingType)type isOn:(BOOL)isOn;
@end

@interface YYIInputSettingVC ()<UITableViewDataSource, UITableViewDelegate> {
    NSArray <NSArray *> *_dataArray;
    NSArray *_sectionTitles;
    YYIKBSettingModel *_settingModel;
}
@property (weak, nonatomic) IBOutlet UITableView *tableView;

@end

@implementation YYIInputSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBar.barTintColor = [UIColor whiteColor];
    self.title = @"输入设置";
    [_tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYISettingCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"defaultCell"];
    [_tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYISwitchSettingCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"switchCell"];
    _tableView.rowHeight = 54;

    [self loadData];

}

#pragma mark - Actions
- (void)loadData {
    _settingModel = [[YYILocalStorageManager share] inputSetting];

    _dataArray = @[
        @[
            [YYIInputSettingModel modelWithName:@"繁体输入" type:YYIInputSettingTypeTraditional isOn:_settingModel.jianFanChange],
            [YYIInputSettingModel modelWithName:@"中文联想" type:YYIInputSettingTypeChineseThink isOn:_settingModel.chineseThink],
            [YYIInputSettingModel modelWithName:@"中文联想显示时间" type:YYIInputSettingTypeDate isOn:_settingModel.datePredict],
            [YYIInputSettingModel modelWithName:@"空格选择联想" type:YYIInputSettingTypeSpaceThink isOn:_settingModel.spaceThink],
            [YYIInputSettingModel modelWithName:@"中英混输" type:YYIInputSettingTypeCnEn isOn:_settingModel.cnEnInput],
        ],
        @[
            [YYIInputSettingModel modelWithName:@"自动首字母大写" type:YYIInputSettingTypeAutoShift isOn:_settingModel.autoShift],
        ],
        @[
            [YYIInputSettingModel modelWithName:@"候选词中显示Emoji表情" type:YYIInputSettingTypeShowEmoji isOn:_settingModel.showEmoji]
        ],
    ];

    _sectionTitles = @[@"中文", @"英文", @"表情"];
}

- (void)saveData {
    [[YYILocalStorageManager share] saveInputSetting:_settingModel];
}

- (void)settingValueChanged:(YYIInputSettingType)type value:(BOOL)value indexPath:(NSIndexPath *)indexPath {
    switch (type) {
        case YYIInputSettingTypeChineseThink:
            _settingModel.chineseThink = value;
            _settingModel.spaceThink = _settingModel.chineseThink && _settingModel.spaceThink;
            for (YYISwitchSettingCell *cell in _tableView.visibleCells) {
                if ([cell isKindOfClass:[YYISwitchSettingCell class]] && cell.switchButton.tag == YYIInputSettingTypeSpaceThink) {
                    cell.switchButton.on = _settingModel.spaceThink;
                    cell.switchButton.enabled = _settingModel.chineseThink;
                    break;
                }
            }
            break;
        case YYIInputSettingTypeSpaceThink:
            _settingModel.spaceThink = value;
            break;
        case YYIInputSettingTypeAutoShift:
            _settingModel.autoShift = value;
            break;
        case YYIInputSettingTypeShowEmoji:
            _settingModel.showEmoji = value;
            break;
        case YYIInputSettingTypeTraditional:
            _settingModel.jianFanChange = value;
            break;
        case YYIInputSettingTypeCnEn:
            _settingModel.cnEnInput = value;
            break;
        case YYIInputSettingTypeDate:
            _settingModel.datePredict = value;
            break;
        default:
            break;
    }

    YYIInputSettingModel *model = _dataArray[indexPath.section][indexPath.row];
    model.isOn = value;
    [self saveData];

}

#pragma mark - delegate
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIInputSettingModel *model = _dataArray[indexPath.section][indexPath.row];

//    if (model.type == YYIInputSettingTypeFuzzy) {
//        YYISettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"defaultCell" forIndexPath:indexPath];
//        cell.titleLabel.text = model.name;
//        cell.valueLabel.text = model.isOn ? @"打开" : @"关闭";
//        return cell;
//    } else {
        YYISwitchSettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"switchCell" forIndexPath:indexPath];
        cell.titleLabel.text = model.name;
        cell.switchButton.on = model.isOn;
        cell.switchButton.tag = model.type;
        if (model.type == YYIInputSettingTypeSpaceThink) {
            cell.switchButton.enabled = _settingModel.chineseThink;
        }
        __weak typeof(self)wSelf = self;
        cell.switchButtonValueChanged = ^(BOOL isOn, UITableViewCell * _Nonnull cell) {
            __strong typeof(wSelf)self = wSelf;
            [self settingValueChanged:model.type value:isOn indexPath:indexPath];
        };
        return cell;
//    }

}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(tableView.frame), 40)];
    view.backgroundColor = [UIColor yyi_colorWithHexString:@"#F5F5F5"];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(16, 16, CGRectGetWidth(view.bounds), 16)];
    label.textColor = [UIColor yyi_colorWithHexString:@"#888888"];
    label.font = [UIFont systemFontOfSize:12];
    label.text = _sectionTitles[section];
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 40;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return _dataArray.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _dataArray[section].count;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {

}

@end

@implementation YYIInputSettingModel
+ (YYIInputSettingModel *)modelWithName:(NSString *)name type:(YYIInputSettingType)type isOn:(BOOL)isOn {
    YYIInputSettingModel *model = [YYIInputSettingModel new];
    model.name = name;
    model.type = type;
    model.isOn = isOn;
    return model;
}

@end
