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
    /// 双拼方案
    YYIInputSettingTypeDoublePinyinSchema,
    /// 双拼按键提示
    YYIInputSettingTypeDoublePinyinMnemonic,
};

@interface YYIInputSettingModel : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *detail;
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
    self.navigationController.navigationBar.barTintColor = [UIColor yyi_pageBackgroundColor];
    _tableView.backgroundColor = [UIColor yyi_pageBackgroundColor];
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
            [self doublePinyinSchemaModel],
            [YYIInputSettingModel modelWithName:@"双拼按键提示" type:YYIInputSettingTypeDoublePinyinMnemonic isOn:_settingModel.doublePinyinMnemonic],
        ],
        @[
            [YYIInputSettingModel modelWithName:@"自动首字母大写" type:YYIInputSettingTypeAutoShift isOn:_settingModel.autoShift],
        ],
        @[
            [YYIInputSettingModel modelWithName:@"候选词中显示Emoji表情" type:YYIInputSettingTypeShowEmoji isOn:_settingModel.showEmoji]
        ],
    ];

    _sectionTitles = @[@"中文", @"双拼", @"英文", @"表情"];
}

- (YYIInputSettingModel *)doublePinyinSchemaModel {
    YYIInputSettingModel *model = [YYIInputSettingModel modelWithName:@"双拼方案" type:YYIInputSettingTypeDoublePinyinSchema isOn:NO];
    model.detail = [YYIKBSettingModel doublePinyinDisplayNameForSchema:_settingModel.doublePinyinSchema];
    return model;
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
        case YYIInputSettingTypeDoublePinyinMnemonic:
            _settingModel.doublePinyinMnemonic = value;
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

    if (model.type == YYIInputSettingTypeDoublePinyinSchema) {
        YYISettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"defaultCell" forIndexPath:indexPath];
        cell.titleLabel.text = model.name;
        cell.valueLabel.text = model.detail;
        return cell;
    }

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
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(tableView.frame), 40)];
    view.backgroundColor = [UIColor yyi_pageBackgroundColor];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(16, 16, CGRectGetWidth(view.bounds), 16)];
    label.textColor = [UIColor yyi_detailColor];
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
    YYIInputSettingModel *model = _dataArray[indexPath.section][indexPath.row];
    if (model.type == YYIInputSettingTypeDoublePinyinSchema) {
        [self showDoublePinyinSchemaPicker];
    }
}

- (void)showDoublePinyinSchemaPicker {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"双拼方案" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSString *schema in [YYIKBSettingModel doublePinyinSchemaIdentifiers]) {
        NSString *name = [YYIKBSettingModel doublePinyinDisplayNameForSchema:schema];
        BOOL selected = [schema isEqualToString:_settingModel.doublePinyinSchema];
        NSString *title = selected ? [NSString stringWithFormat:@"✓ %@", name] : name;
        [alert addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            self->_settingModel.doublePinyinSchema = schema;
            [self saveData];
            [self loadData];
            [self.tableView reloadData];
        }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];

    if (alert.popoverPresentationController) {
        alert.popoverPresentationController.sourceView = self.view;
        alert.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1);
    }
    [self presentViewController:alert animated:YES completion:nil];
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
