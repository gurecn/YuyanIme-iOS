//
//  YYIKeyboardFeedbackSettingVC.m
//  YYIKeyboard
//

#import "YYIKeyboardFeedbackSettingVC.h"
#import "YYILocalStorageManager.h"
#import "../../Keyboard/KeyboardViews/YYIKeyboardFeedbackManager.h"

@interface YYIKeyboardFeedbackSettingVC ()
@property (nonatomic, strong) YYISwitchRowView *soundSwitchRow;
@property (nonatomic, strong) YYISliderRowView *soundSliderRow;
@property (nonatomic, strong) YYISwitchRowView *vibrationSwitchRow;
@property (nonatomic, strong) YYISliderRowView *vibrationSliderRow;
@property (nonatomic, assign) NSInteger lastPreviewVibrationLevel;
@end

@implementation YYIKeyboardFeedbackSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"按键效果";
    [YYIKeyboardFeedbackManager share].enable = YES;

    YYILocalStorageManager *storage = [YYILocalStorageManager share];
    BOOL soundOn = storage.keyPressSoundEnable;
    NSInteger soundLevel = MIN(MAX(storage.keyPressSoundLevel, 0), 100);
    BOOL vibrationOn = storage.keyPressVibrationEnable;
    NSInteger vibrationLevel = MIN(MAX(storage.keyPressVibrationLevel, 1), 6);
    self.lastPreviewVibrationLevel = vibrationLevel;

    __weak typeof(self) weakSelf = self;

    [self addSectionTitle:@"按键音量"];
    YYISwitchRowView *soundSwitch = [[YYISwitchRowView alloc] initWithTitle:@"按键音量"
                                                                   subtitle:nil
                                                                       isOn:soundOn
                                                                  defaultOn:YES
                                                                   onToggle:^(BOOL isOn) {
        [weakSelf applySoundEnabled:isOn];
    } onReset:^{
        [weakSelf applySoundEnabled:YES];
    }];
    YYISliderRowView *soundSlider = [[YYISliderRowView alloc] initWithTitle:@"音量大小"
                                                                    minimum:0
                                                                    maximum:100
                                                                       step:1
                                                                       unit:nil
                                                               defaultValue:@50
                                                                 tickLabels:@[@"小", @"大"]
                                                                      value:soundLevel
                                                             onPreviewStart:nil
                                                             onPreviewValue:nil
                                                                   onCommit:^(NSInteger value) {
        [weakSelf commitSoundLevel:value];
    } onReset:^{
        [weakSelf resetSoundLevel];
    }];
    soundSlider.rowEnabled = soundOn;
    self.soundSwitchRow = soundSwitch;
    self.soundSliderRow = soundSlider;
    UIStackView *soundCard = [self addCard];
    [self addRow:soundSwitch toCard:soundCard];
    [self addRow:soundSlider toCard:soundCard];

    [self addSectionTitle:@"按键振动"];
    YYISwitchRowView *vibrationSwitch = [[YYISwitchRowView alloc] initWithTitle:@"按键振动"
                                                                       subtitle:nil
                                                                           isOn:vibrationOn
                                                                      defaultOn:YES
                                                                       onToggle:^(BOOL isOn) {
        [weakSelf applyVibrationEnabled:isOn];
    } onReset:^{
        [weakSelf applyVibrationEnabled:YES];
    }];
    YYISliderRowView *vibrationSlider = [[YYISliderRowView alloc] initWithTitle:@"振动强度"
                                                                        minimum:1
                                                                        maximum:6
                                                                           step:1
                                                                           unit:nil
                                                                   defaultValue:@1
                                                                     tickLabels:@[@"跟随系统", @"弱", @"较弱", @"适中", @"较强", @"强"]
                                                                          value:vibrationLevel
                                                                 onPreviewStart:nil
                                                                 onPreviewValue:nil
                                                                       onCommit:^(NSInteger value) {
        [weakSelf commitVibrationLevel:value];
    } onReset:^{
        [weakSelf resetVibrationLevel];
    }];
    vibrationSlider.rowEnabled = vibrationOn;
    self.vibrationSwitchRow = vibrationSwitch;
    self.vibrationSliderRow = vibrationSlider;
    UIStackView *vibrationCard = [self addCard];
    [self addRow:vibrationSwitch toCard:vibrationCard];
    [self addRow:vibrationSlider toCard:vibrationCard];
}

#pragma mark - Sound

- (void)applySoundEnabled:(BOOL)isOn {
    YYILocalStorageManager *storage = [YYILocalStorageManager share];
    BOOL changed = storage.keyPressSoundEnable != isOn;
    storage.keyPressSoundEnable = isOn;
    self.soundSwitchRow.on = isOn;
    self.soundSliderRow.rowEnabled = isOn;
    if (isOn && changed) {
        [[YYIKeyboardFeedbackManager share] playEffect:YYIKeySoundEffectStandard];
    }
}

- (void)commitSoundLevel:(NSInteger)value {
    NSInteger level = MIN(MAX(value, 0), 100);
    [YYILocalStorageManager share].keyPressSoundLevel = level;
    if ([YYILocalStorageManager share].keyPressSoundEnable) {
        [[YYIKeyboardFeedbackManager share] playEffect:YYIKeySoundEffectStandard];
    }
}

- (void)resetSoundLevel {
    [YYILocalStorageManager share].keyPressSoundLevel = 50;
    if ([YYILocalStorageManager share].keyPressSoundEnable) {
        [[YYIKeyboardFeedbackManager share] playEffect:YYIKeySoundEffectStandard];
    }
}

#pragma mark - Vibration

- (void)applyVibrationEnabled:(BOOL)isOn {
    YYILocalStorageManager *storage = [YYILocalStorageManager share];
    BOOL changed = storage.keyPressVibrationEnable != isOn;
    storage.keyPressVibrationEnable = isOn;
    self.vibrationSwitchRow.on = isOn;
    self.vibrationSliderRow.rowEnabled = isOn;
    if (isOn && changed) {
        [[YYIKeyboardFeedbackManager share] vibrate];
    }
}

- (void)commitVibrationLevel:(NSInteger)value {
    NSInteger level = MIN(MAX(value, 1), 6);
    [YYILocalStorageManager share].keyPressVibrationLevel = level;
    if (level != self.lastPreviewVibrationLevel) {
        self.lastPreviewVibrationLevel = level;
        if ([YYILocalStorageManager share].keyPressVibrationEnable) {
            [[YYIKeyboardFeedbackManager share] vibrate];
        }
    }
}

- (void)resetVibrationLevel {
    [YYILocalStorageManager share].keyPressVibrationLevel = 1;
    if (self.lastPreviewVibrationLevel != 1) {
        self.lastPreviewVibrationLevel = 1;
        if ([YYILocalStorageManager share].keyPressVibrationEnable) {
            [[YYIKeyboardFeedbackManager share] vibrate];
        }
    }
}

@end
