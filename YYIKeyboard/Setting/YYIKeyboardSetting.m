//
//  YYIKeyboardSetting.m
//  YYIKeyboard
//
//

#import "YYIKeyboardSetting.h"
#import <math.h>
#import "YYILocalStorageManager.h"
#import "YYIKBSettingModel.h"
#import "YYIPreviewViews.h"

@interface YYIKeyboardSetting ()
@property (nonatomic, strong) NSArray<NSNumber *> *fontSizeArray;
@property (nonatomic, strong) YYIKBSettingModel *settingModel;
@property (nonatomic, strong) YYICandidatePreviewView *candidatePreview;
@property (nonatomic, strong) YYIKeyPressPreviewView *keyPreview;
@property (nonatomic, strong) YYISwitchRowView *balloonRow;
@property (nonatomic, strong) YYISliderRowView *longPressRow;
@property (nonatomic, strong) YYIInputAssistPreviewView *assistPreview;
@property (nonatomic, strong) YYISwitchRowView *spaceSwipeRow;
@property (nonatomic, strong) YYISliderRowView *swipeSpeedRow;
@property (nonatomic, strong) YYILx17LayoutPreviewView *layoutPreview;
@property (nonatomic, strong) YYISwitchRowView *lx17PrefixRow;
@end

@implementation YYIKeyboardSetting

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"键盘设置";
    self.fontSizeArray = @[@18, @21, @24, @30, @40];
    self.settingModel = [[YYILocalStorageManager share] inputSetting];
    [self buildPage];
}

#pragma mark - Build

- (void)buildPage {
    __weak typeof(self) weakSelf = self;
    YYIKBSettingModel *model = self.settingModel;

    NSArray<NSString *> *fontSizeTitles = @[@"小", @"偏小", @"标准", @"偏大", @"大"];
    CGFloat fontSize = [YYILocalStorageManager share].candidateFontSize;
    NSInteger fontSizeIndex = [self.fontSizeArray indexOfObject:@((NSInteger)fontSize)];
    // 旧版本存下的字号可能不在新档位里，控件就近显示，不改写存储值，重新选档后才保存
    if (fontSizeIndex == NSNotFound) {
        fontSizeIndex = 0;
        for (NSInteger i = 1; i < (NSInteger)self.fontSizeArray.count; i++) {
            if (fabs([self.fontSizeArray[i] doubleValue] - fontSize) <
                fabs([self.fontSizeArray[fontSizeIndex] doubleValue] - fontSize)) {
                fontSizeIndex = i;
            }
        }
    }

    self.candidatePreview = [[YYICandidatePreviewView alloc] initWithFrame:CGRectZero];
    self.candidatePreview.candidateSizeDp = fontSize;
    YYIChipsRowView *chipsRow = [[YYIChipsRowView alloc] initWithTitle:@"候选词大小"
                                                             subtitle:nil
                                                              options:fontSizeTitles
                                                        selectedIndex:fontSizeIndex
                                                             onChange:^(NSInteger index) {
        [weakSelf applyCandidateFontSizeIndex:index];
    }];

    [self addSectionTitle:@"候选词"];
    [self addPreviewCardWithPreview:self.candidatePreview rows:@[
        chipsRow,
    ]];

    self.keyPreview = [[YYIKeyPressPreviewView alloc] initWithFrame:CGRectZero];
    self.keyPreview.balloonShow = model.keyboardBalloonShow;
    self.keyPreview.longPressTimeout = model.longPressTimeout;

    self.balloonRow = [[YYISwitchRowView alloc] initWithTitle:@"按键气泡"
                                                     subtitle:nil
                                                         isOn:model.keyboardBalloonShow
                                                    defaultOn:NO
                                                     onToggle:^(BOOL isOn) {
        [weakSelf applyKeyboardBalloonShow:isOn];
    } onReset:^{
        [weakSelf applyKeyboardBalloonShow:NO];
    }];
    self.longPressRow = [[YYISliderRowView alloc] initWithTitle:@"按键长按灵敏度"
                                                       minimum:100
                                                       maximum:700
                                                          step:50
                                                          unit:@" 毫秒"
                                                  defaultValue:@400
                                                    tickLabels:nil
                                                         value:model.longPressTimeout
                                                onPreviewStart:^{
        [weakSelf.keyPreview showScenario:YYIKeyPressPreviewScenarioLongPress];
        [weakSelf activatePreview:weakSelf.keyPreview];
    } onPreviewValue:^(NSInteger value) {
        weakSelf.keyPreview.longPressTimeout = value;
    } onCommit:^(NSInteger value) {
        [weakSelf commitLongPressTimeout:value];
    } onReset:^{
        [weakSelf resetLongPressTimeout];
    }];

    [self addSectionTitle:@"按键"];
    [self addPreviewCardWithPreview:self.keyPreview rows:@[
        self.balloonRow,
        self.longPressRow,
    ]];

    NSInteger speed = model.spaceSwipeMoveCursorSpeed > 0 ? model.spaceSwipeMoveCursorSpeed : 10;
    speed = MIN(MAX(speed, 1), 50);

    self.assistPreview = [[YYIInputAssistPreviewView alloc] initWithFrame:CGRectZero];
    self.assistPreview.spaceSwipeEnabled = model.spaceSwipeMoveCursor;
    self.assistPreview.swipeSpeed = speed;

    self.spaceSwipeRow = [[YYISwitchRowView alloc] initWithTitle:@"滑动空格键移动光标"
                                                        subtitle:nil
                                                            isOn:model.spaceSwipeMoveCursor
                                                       defaultOn:YES
                                                        onToggle:^(BOOL isOn) {
        [weakSelf applySpaceSwipeMoveCursor:isOn];
    } onReset:^{
        [weakSelf applySpaceSwipeMoveCursor:YES];
    }];
    self.swipeSpeedRow = [[YYISliderRowView alloc] initWithTitle:@"触发移动光标所需距离"
                                                        minimum:1
                                                        maximum:50
                                                           step:1
                                                           unit:@" pt"
                                                   defaultValue:@10
                                                     tickLabels:nil
                                                          value:speed
                                                 onPreviewStart:^{
        [weakSelf activatePreview:weakSelf.assistPreview];
    } onPreviewValue:^(NSInteger value) {
        weakSelf.assistPreview.swipeSpeed = value;
    } onCommit:^(NSInteger value) {
        [weakSelf commitSwipeSpeed:value];
    } onReset:^{
        [weakSelf resetSwipeSpeed];
    }];
    self.swipeSpeedRow.rowEnabled = model.spaceSwipeMoveCursor;

    [self addSectionTitle:@"输入辅助"];
    [self addPreviewCardWithPreview:self.assistPreview rows:@[
        self.spaceSwipeRow,
        self.swipeSpeedRow,
    ]];

    self.layoutPreview = [[YYILx17LayoutPreviewView alloc] initWithFrame:CGRectZero];
    self.layoutPreview.leftPrefix = model.lx17WithLeftPrefix;

    self.lx17PrefixRow = [[YYISwitchRowView alloc] initWithTitle:@"乱序17键盘显示拼音选择"
                                                        subtitle:nil
                                                            isOn:model.lx17WithLeftPrefix
                                                       defaultOn:YES
                                                        onToggle:^(BOOL isOn) {
        [weakSelf applyLx17WithLeftPrefix:isOn];
    } onReset:^{
        [weakSelf applyLx17WithLeftPrefix:YES];
    }];

    [self addSectionTitle:@"键盘布局"];
    [self addPreviewCardWithPreview:self.layoutPreview rows:@[
        self.lx17PrefixRow,
    ]];
}

#pragma mark - Apply

- (void)saveSetting {
    // 键盘内长按 Shift 可能已切换拼写/直输，保存前以存储为准，避免被本页旧快照覆盖
    self.settingModel.searchEnglishCell = [[YYILocalStorageManager share] searchEnglishCellEnabled];
    [[YYILocalStorageManager share] saveInputSetting:self.settingModel];
}

- (void)applyCandidateFontSizeIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.fontSizeArray.count) {
        return;
    }
    CGFloat size = [self.fontSizeArray[index] doubleValue];
    [YYILocalStorageManager share].candidateFontSize = size;
    self.candidatePreview.candidateSizeDp = size;
    [self activatePreview:self.candidatePreview];
}

- (void)applySpaceSwipeMoveCursor:(BOOL)isOn {
    self.settingModel.spaceSwipeMoveCursor = isOn;
    self.spaceSwipeRow.on = isOn;
    [self saveSetting];
    self.swipeSpeedRow.rowEnabled = isOn;
    self.assistPreview.spaceSwipeEnabled = isOn;
    [self activatePreview:self.assistPreview];
}

- (void)commitSwipeSpeed:(NSInteger)value {
    NSInteger speed = MIN(MAX(value, 1), 50);
    self.settingModel.spaceSwipeMoveCursorSpeed = speed;
    [self saveSetting];
    self.assistPreview.swipeSpeed = speed;
}

- (void)resetSwipeSpeed {
    [self commitSwipeSpeed:10];
    [self activatePreview:self.assistPreview];
}

- (void)applyKeyboardBalloonShow:(BOOL)isOn {
    self.settingModel.keyboardBalloonShow = isOn;
    self.balloonRow.on = isOn;
    [self saveSetting];
    self.keyPreview.balloonShow = isOn;
    [self.keyPreview showScenario:YYIKeyPressPreviewScenarioTap];
    [self activatePreview:self.keyPreview];
}

- (void)commitLongPressTimeout:(NSInteger)value {
    NSInteger timeout = MIN(MAX(value, 100), 700);
    self.settingModel.longPressTimeout = timeout;
    [self saveSetting];
    self.keyPreview.longPressTimeout = timeout;
}

- (void)resetLongPressTimeout {
    [self commitLongPressTimeout:400];
    [self.keyPreview showScenario:YYIKeyPressPreviewScenarioLongPress];
    [self activatePreview:self.keyPreview];
}

- (void)applyLx17WithLeftPrefix:(BOOL)isOn {
    self.settingModel.lx17WithLeftPrefix = isOn;
    self.lx17PrefixRow.on = isOn;
    [self saveSetting];
    self.layoutPreview.leftPrefix = isOn;
    [self activatePreview:self.layoutPreview];
}

@end
