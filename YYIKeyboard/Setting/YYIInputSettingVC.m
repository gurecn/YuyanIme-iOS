//
//  YYIInputSettingVC.m
//  YYIKeyboard
//
//


#import "YYIInputSettingVC.h"
#import "YYIKBSettingModel.h"
#import "YYILocalStorageManager.h"
#import "YYIPreviewViews.h"

@interface YYIInputSettingVC ()
@property (nonatomic, strong) YYIKBSettingModel *settingModel;
@property (nonatomic, strong) YYIChineseInputPreviewView *chinesePreview;
@property (nonatomic, strong) YYIDoublePinyinPreviewView *doublePinyinPreview;
@property (nonatomic, strong) YYIEnglishInputPreviewView *englishPreview;
@property (nonatomic, strong) YYIEmojiInputPreviewView *emojiPreview;
@property (nonatomic, strong) YYISwitchRowView *traditionalRow;
@property (nonatomic, strong) YYISwitchRowView *extendedCharsetRow;
@property (nonatomic, strong) YYISwitchRowView *chineseThinkRow;
@property (nonatomic, strong) YYISwitchRowView *dateRow;
@property (nonatomic, strong) YYISwitchRowView *spaceThinkRow;
@property (nonatomic, strong) YYISwitchRowView *cnEnRow;
@property (nonatomic, strong) YYINavRowView *schemaRow;
@property (nonatomic, strong) YYISwitchRowView *mnemonicRow;
@property (nonatomic, strong) YYISwitchRowView *spellModeRow;
@property (nonatomic, strong) YYISwitchRowView *spaceAutoRow;
@property (nonatomic, strong) YYISwitchRowView *showEmojiRow;
@end

@implementation YYIInputSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"输入设置";
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleWillEnterForeground:)
                                                 name:UIApplicationWillEnterForegroundNotification
                                               object:nil];
    [[YYILocalStorageManager share] reloadUserDefaults];
    self.settingModel = [[YYILocalStorageManager share] inputSetting];
    [self buildPage];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshSettingsFromStorage];
}

- (void)handleWillEnterForeground:(NSNotification *)notification {
    // 键盘扩展可能已通过长按 Shift 修改同一键，回到前台时同步页面与存储快照
    [self refreshSettingsFromStorage];
}

- (void)refreshSettingsFromStorage {
    [[YYILocalStorageManager share] reloadUserDefaults];
    self.settingModel = [[YYILocalStorageManager share] inputSetting];
    [self syncUIWithModel:self.settingModel];
}

- (void)syncUIWithModel:(YYIKBSettingModel *)model {
    self.chinesePreview.traditional = model.jianFanChange;
    self.chinesePreview.association = model.chineseThink;
    self.chinesePreview.associationDate = model.datePredict;
    self.chinesePreview.cnEnInput = model.cnEnInput;
    self.traditionalRow.on = model.jianFanChange;
    self.extendedCharsetRow.on = model.extendedCharset;
    self.chineseThinkRow.on = model.chineseThink;
    self.dateRow.on = model.datePredict;
    self.spaceThinkRow.on = model.spaceThink;
    self.spaceThinkRow.rowEnabled = model.chineseThink;
    self.cnEnRow.on = model.cnEnInput;

    self.doublePinyinPreview.schemaIdentifier = model.doublePinyinSchema;
    self.doublePinyinPreview.showMnemonic = model.doublePinyinMnemonic;
    self.schemaRow.value = [YYIKBSettingModel doublePinyinDisplayNameForSchema:model.doublePinyinSchema];
    self.mnemonicRow.on = model.doublePinyinMnemonic;

    self.englishPreview.completionEnabled = model.searchEnglishCell;
    self.englishPreview.spaceAuto = model.abcSpaceAuto;
    self.spellModeRow.on = model.searchEnglishCell;
    self.spaceAutoRow.on = model.abcSpaceAuto;
    self.spaceAutoRow.rowEnabled = model.searchEnglishCell;

    self.emojiPreview.showEmoji = model.showEmoji;
    self.showEmojiRow.on = model.showEmoji;
}

- (void)saveData {
    // 键盘内长按 Shift 可能已切换拼写/直输，保存前以存储为准，避免被本页旧快照覆盖
    self.settingModel.searchEnglishCell = [[YYILocalStorageManager share] searchEnglishCellEnabled];
    [[YYILocalStorageManager share] saveInputSetting:self.settingModel];
}

#pragma mark - Build

- (void)buildPage {
    YYIKBSettingModel *model = self.settingModel;
    __weak typeof(self) weakSelf = self;

    self.chinesePreview = [[YYIChineseInputPreviewView alloc] initWithFrame:CGRectZero];
    self.chinesePreview.traditional = model.jianFanChange;
    self.chinesePreview.association = model.chineseThink;
    self.chinesePreview.associationDate = model.datePredict;
    self.chinesePreview.cnEnInput = model.cnEnInput;

    self.traditionalRow = [[YYISwitchRowView alloc] initWithTitle:@"繁体输入"
                                                         subtitle:nil
                                                             isOn:model.jianFanChange
                                                        defaultOn:NO
                                                         onToggle:^(BOOL isOn) {
        [weakSelf applyTraditional:isOn];
    } onReset:^{
        [weakSelf applyTraditional:NO];
    }];
    self.extendedCharsetRow = [[YYISwitchRowView alloc] initWithTitle:@"生僻字"
                                                             subtitle:@"显示扩展区生僻字"
                                                                 isOn:model.extendedCharset
                                                            defaultOn:NO
                                                             onToggle:^(BOOL isOn) {
        [weakSelf applyExtendedCharset:isOn];
    } onReset:^{
        [weakSelf applyExtendedCharset:NO];
    }];
    self.chineseThinkRow = [[YYISwitchRowView alloc] initWithTitle:@"中文联想"
                                                          subtitle:nil
                                                              isOn:model.chineseThink
                                                         defaultOn:YES
                                                          onToggle:^(BOOL isOn) {
        [weakSelf applyChineseThink:isOn];
    } onReset:^{
        [weakSelf applyChineseThink:YES];
    }];
    self.dateRow = [[YYISwitchRowView alloc] initWithTitle:@"中文联想显示时间"
                                                   subtitle:nil
                                                       isOn:model.datePredict
                                                  defaultOn:YES
                                                   onToggle:^(BOOL isOn) {
        [weakSelf applyDatePredict:isOn];
    } onReset:^{
        [weakSelf applyDatePredict:YES];
    }];
    self.spaceThinkRow = [[YYISwitchRowView alloc] initWithTitle:@"空格选择联想"
                                                         subtitle:nil
                                                             isOn:model.spaceThink
                                                        defaultOn:NO
                                                         onToggle:^(BOOL isOn) {
        [weakSelf applySpaceThink:isOn];
    } onReset:^{
        [weakSelf applySpaceThink:NO];
    }];
    self.spaceThinkRow.rowEnabled = model.chineseThink;
    self.cnEnRow = [[YYISwitchRowView alloc] initWithTitle:@"中英混输"
                                                   subtitle:nil
                                                       isOn:model.cnEnInput
                                                  defaultOn:YES
                                                   onToggle:^(BOOL isOn) {
        [weakSelf applyCnEnInput:isOn];
    } onReset:^{
        [weakSelf applyCnEnInput:YES];
    }];

    [self addSectionTitle:@"中文"];
    [self addPreviewCardWithPreview:self.chinesePreview rows:@[
        self.traditionalRow,
        self.extendedCharsetRow,
        self.chineseThinkRow,
        self.dateRow,
        self.spaceThinkRow,
        self.cnEnRow,
    ]];

    self.doublePinyinPreview = [[YYIDoublePinyinPreviewView alloc] initWithFrame:CGRectZero];
    self.doublePinyinPreview.schemaIdentifier = model.doublePinyinSchema;
    self.doublePinyinPreview.showMnemonic = model.doublePinyinMnemonic;

    self.schemaRow = [[YYINavRowView alloc] initWithTitle:@"双拼方案"
                                                 subtitle:nil
                                                    value:[YYIKBSettingModel doublePinyinDisplayNameForSchema:model.doublePinyinSchema]
                                             showsChevron:YES
                                                    onTap:^{
        [weakSelf showDoublePinyinSchemaPicker];
    }];
    self.mnemonicRow = [[YYISwitchRowView alloc] initWithTitle:@"双拼按键提示"
                                                       subtitle:nil
                                                           isOn:model.doublePinyinMnemonic
                                                      defaultOn:NO
                                                       onToggle:^(BOOL isOn) {
        [weakSelf applyDoublePinyinMnemonic:isOn];
    } onReset:^{
        [weakSelf applyDoublePinyinMnemonic:NO];
    }];

    [self addSectionTitle:@"双拼"];
    [self addPreviewCardWithPreview:self.doublePinyinPreview rows:@[
        self.schemaRow,
        self.mnemonicRow,
    ]];

    self.englishPreview = [[YYIEnglishInputPreviewView alloc] initWithFrame:CGRectZero];
    self.englishPreview.completionEnabled = model.searchEnglishCell;
    self.englishPreview.spaceAuto = model.abcSpaceAuto;

    self.spellModeRow = [[YYISwitchRowView alloc] initWithTitle:@"拼写模式（单词自动补全）"
                                                      subtitle:nil
                                                          isOn:model.searchEnglishCell
                                                     defaultOn:YES
                                                      onToggle:^(BOOL isOn) {
        [weakSelf applySearchEnglishCell:isOn];
    } onReset:^{
        [weakSelf applySearchEnglishCell:YES];
    }];
    self.spaceAutoRow = [[YYISwitchRowView alloc] initWithTitle:@"英文单词自动追加空格"
                                                       subtitle:nil
                                                           isOn:model.abcSpaceAuto
                                                      defaultOn:NO
                                                       onToggle:^(BOOL isOn) {
        [weakSelf applyAbcSpaceAuto:isOn];
    } onReset:^{
        [weakSelf applyAbcSpaceAuto:NO];
    }];
    self.spaceAutoRow.rowEnabled = model.searchEnglishCell;

    [self addSectionTitle:@"英文"];
    [self addPreviewCardWithPreview:self.englishPreview rows:@[
        self.spellModeRow,
        self.spaceAutoRow,
    ]];

    self.emojiPreview = [[YYIEmojiInputPreviewView alloc] initWithFrame:CGRectZero];
    self.emojiPreview.showEmoji = model.showEmoji;
    self.showEmojiRow = [[YYISwitchRowView alloc] initWithTitle:@"候选词中显示Emoji表情"
                                                       subtitle:nil
                                                           isOn:model.showEmoji
                                                      defaultOn:YES
                                                       onToggle:^(BOOL isOn) {
        [weakSelf applyShowEmoji:isOn];
    } onReset:^{
        [weakSelf applyShowEmoji:YES];
    }];

    [self addSectionTitle:@"表情"];
    [self addPreviewCardWithPreview:self.emojiPreview rows:@[
        self.showEmojiRow,
    ]];
}

#pragma mark - Apply

- (void)applyTraditional:(BOOL)isOn {
    self.settingModel.jianFanChange = isOn;
    self.traditionalRow.on = isOn;
    [self saveData];
    self.chinesePreview.traditional = isOn;
    [self.chinesePreview showScenario:YYIChinesePreviewScenarioShijian];
    [self activatePreview:self.chinesePreview];
}

- (void)applyExtendedCharset:(BOOL)isOn {
    self.settingModel.extendedCharset = isOn;
    self.extendedCharsetRow.on = isOn;
    [self saveData];
}

- (void)applyChineseThink:(BOOL)isOn {
    self.settingModel.chineseThink = isOn;
    // 关闭中文联想后，空格选择联想无从生效，一并关闭
    self.settingModel.spaceThink = isOn && self.settingModel.spaceThink;
    self.chineseThinkRow.on = isOn;
    self.spaceThinkRow.on = self.settingModel.spaceThink;
    self.spaceThinkRow.rowEnabled = isOn;
    [self saveData];
    self.chinesePreview.association = isOn;
    [self.chinesePreview showScenario:YYIChinesePreviewScenarioShijian];
    [self activatePreview:self.chinesePreview];
}

- (void)applyDatePredict:(BOOL)isOn {
    self.settingModel.datePredict = isOn;
    self.dateRow.on = isOn;
    [self saveData];
    self.chinesePreview.associationDate = isOn;
    [self.chinesePreview showScenario:YYIChinesePreviewScenarioShijian];
    [self activatePreview:self.chinesePreview];
}

- (void)applySpaceThink:(BOOL)isOn {
    if (!self.settingModel.chineseThink) {
        self.spaceThinkRow.on = self.settingModel.spaceThink;
        return;
    }
    self.settingModel.spaceThink = isOn;
    self.spaceThinkRow.on = isOn;
    [self saveData];
    [self.chinesePreview showScenario:YYIChinesePreviewScenarioShijian];
    [self activatePreview:self.chinesePreview];
}

- (void)applyCnEnInput:(BOOL)isOn {
    self.settingModel.cnEnInput = isOn;
    self.cnEnRow.on = isOn;
    [self saveData];
    self.chinesePreview.cnEnInput = isOn;
    [self.chinesePreview showScenario:YYIChinesePreviewScenarioHell];
    [self activatePreview:self.chinesePreview];
}

- (void)applyDoublePinyinMnemonic:(BOOL)isOn {
    self.settingModel.doublePinyinMnemonic = isOn;
    self.mnemonicRow.on = isOn;
    [self saveData];
    self.doublePinyinPreview.showMnemonic = isOn;
    [self activatePreview:self.doublePinyinPreview];
}

- (void)applySearchEnglishCell:(BOOL)isOn {
    self.settingModel.searchEnglishCell = isOn;
    // 先写存储，saveData 会以存储为准回填同一值
    [[YYILocalStorageManager share] setSearchEnglishCellEnabled:isOn];
    self.spellModeRow.on = isOn;
    self.spaceAutoRow.rowEnabled = isOn;
    [self saveData];
    self.englishPreview.completionEnabled = isOn;
    [self activatePreview:self.englishPreview];
}

- (void)applyAbcSpaceAuto:(BOOL)isOn {
    if (!self.settingModel.searchEnglishCell) {
        self.spaceAutoRow.on = self.settingModel.abcSpaceAuto;
        return;
    }
    self.settingModel.abcSpaceAuto = isOn;
    self.spaceAutoRow.on = isOn;
    [self saveData];
    self.englishPreview.spaceAuto = isOn;
    [self activatePreview:self.englishPreview];
}

- (void)applyShowEmoji:(BOOL)isOn {
    self.settingModel.showEmoji = isOn;
    self.showEmojiRow.on = isOn;
    [self saveData];
    self.emojiPreview.showEmoji = isOn;
    [self activatePreview:self.emojiPreview];
}

#pragma mark - Double Pinyin Schema

- (void)showDoublePinyinSchemaPicker {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"双拼方案" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSString *schema in [YYIKBSettingModel doublePinyinSchemaIdentifiers]) {
        NSString *name = [YYIKBSettingModel doublePinyinDisplayNameForSchema:schema];
        BOOL selected = [schema isEqualToString:self.settingModel.doublePinyinSchema];
        NSString *title = selected ? [NSString stringWithFormat:@"✓ %@", name] : name;
        [alert addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            self.settingModel.doublePinyinSchema = schema;
            [self saveData];
            self.schemaRow.value = name;
            self.doublePinyinPreview.schemaIdentifier = schema;
            [self activatePreview:self.doublePinyinPreview];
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
