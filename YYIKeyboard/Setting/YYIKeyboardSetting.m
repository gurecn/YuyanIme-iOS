//
//  YYIKeyboardSetting.m
//  YYIKeyboard
//
//

#import "YYIKeyboardSetting.h"
#import <math.h>
#import "YYILocalStorageManager.h"
#import "YYIKBSettingModel.h"
#import "YYISlider.h"
#import "UIColor+YYIColor.h"
#import "../../Keyboard/KeyboardViews/YYIKeyboardFeedbackManager.h"

@interface YYIKeyboardSetting (){
    NSArray *_fontSizeArray;
    NSArray *_fontSizeTitleArray;
    NSArray *_vibrationTitleArray;
    NSInteger _lastPreviewVibrationLevel;
}
@property (weak, nonatomic) IBOutlet UISwitch *volumeSwitchButton;
@property (weak, nonatomic) IBOutlet UISlider *volumeSlider;
@property (weak, nonatomic) IBOutlet UISwitch *vibrationSwitchButton;
@property (weak, nonatomic) IBOutlet UISlider *vibrationSlider;
@property (nonatomic, strong) NSArray<UILabel *> *vibrationTickLabels;
@property (weak, nonatomic) IBOutlet YYISlider *fontSizeSlider;
@property (weak, nonatomic) IBOutlet UILabel *exampleLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *cursorCenterX;
@property (weak, nonatomic) IBOutlet UILabel *fontSizeLabel;
@property (weak, nonatomic) IBOutlet UISwitch *cursorSwitchButton;
@property (weak, nonatomic) IBOutlet UISlider *cursorSpeedSlider;
@property (weak, nonatomic) IBOutlet UILabel *cursorSpeedLabel;

@end

@implementation YYIKeyboardSetting

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"键盘设置";
    [YYIKeyboardFeedbackManager share].enable = YES;
    _volumeSwitchButton.on = [YYILocalStorageManager share].keyPressSoundEnable;
    _volumeSwitchButton.onTintColor = [UIColor yyi_accentColor];
    [_volumeSlider setThumbImage:[UIImage imageNamed:@"yyi_slider_thumb_white"] forState:UIControlStateNormal];
    [_volumeSlider setMinimumTrackImage:[UIImage imageNamed:@"yyi_slider_blue"] forState:UIControlStateNormal];
    [_volumeSlider setMaximumTrackImage:[UIImage imageNamed:@"yyi_slider_gary"] forState:UIControlStateNormal];
    _volumeSlider.minimumValue = 0;
    _volumeSlider.maximumValue = 100;
    _volumeSlider.value = [YYILocalStorageManager share].keyPressSoundLevel;
    _volumeSlider.enabled = _volumeSwitchButton.isOn;
    [_volumeSlider addTarget:self action:@selector(volumeSliderTouchUp:) forControlEvents:UIControlEventTouchUpInside];

    _vibrationTitleArray = @[@"跟随系统", @"弱", @"较弱", @"适中", @"较强", @"强"];
    _vibrationSwitchButton.on = [YYILocalStorageManager share].keyPressVibrationEnable;
    _vibrationSwitchButton.onTintColor = [UIColor yyi_accentColor];
    _vibrationSlider.minimumValue = 1;
    _vibrationSlider.maximumValue = 6;
    [_vibrationSlider setThumbImage:[UIImage imageNamed:@"yyi_slider_thumb_white"] forState:UIControlStateNormal];
    [_vibrationSlider setMinimumTrackImage:[UIImage imageNamed:@"yyi_slider_blue"] forState:UIControlStateNormal];
    [_vibrationSlider setMaximumTrackImage:[UIImage imageNamed:@"yyi_slider_gary"] forState:UIControlStateNormal];
    NSInteger vibrationLevel = [YYILocalStorageManager share].keyPressVibrationLevel;
    _vibrationSlider.value = vibrationLevel;
    _vibrationSlider.enabled = _vibrationSwitchButton.isOn;
    _lastPreviewVibrationLevel = vibrationLevel;
    [_vibrationSlider addTarget:self action:@selector(vibrationSliderTouchUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
    [self setupVibrationTickLabels];

    _fontSizeArray = @[@18, @21, @24, @30, @40];
    _fontSizeTitleArray = @[@"小", @"偏小", @"标准", @"偏大", @"大"];
    
    NSInteger fontSize = [YYILocalStorageManager share].candidateFontSize;
    _exampleLabel.font = [UIFont systemFontOfSize:fontSize];
    // 旧版本存下的字号可能不在新档位里，控件就近显示，不改写存储值，重新选档后才保存
    NSInteger fontSizeIndex = [_fontSizeArray indexOfObject:@(fontSize)];
    if (fontSizeIndex == NSNotFound) {
        fontSizeIndex = 0;
        for (NSInteger i = 1; i < (NSInteger)_fontSizeArray.count; i++) {
            if (fabs([_fontSizeArray[i] doubleValue] - fontSize) <
                fabs([_fontSizeArray[fontSizeIndex] doubleValue] - fontSize)) {
                fontSizeIndex = i;
            }
        }
    }
    _fontSizeSlider.value = fontSizeIndex;
    _fontSizeSlider.minimumTrackTintColor = [UIColor yyi_accentColor];
    _fontSizeSlider.maximumTrackTintColor = [UIColor yyi_trackColor];
    __weak typeof(self)wSelf = self;
    _fontSizeSlider.valueDidChanged = ^(NSInteger value) {
        [wSelf fontSizeSliderValueChanged:value];
    };
    _fontSizeLabel.text = _fontSizeTitleArray[_fontSizeSlider.value];
    [self setupCursorSettings];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutVibrationTickLabels];
}

- (void)setupVibrationTickLabels {
    UIView *container = _vibrationSlider.superview;
    if (!container) return;
    NSMutableArray<UILabel *> *tickLabels = [NSMutableArray arrayWithCapacity:_vibrationTitleArray.count];
    for (NSString *title in _vibrationTitleArray) {
        UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.text = title;
        label.font = [UIFont systemFontOfSize:13];
        label.textColor = [UIColor yyi_detailColor];
        label.textAlignment = NSTextAlignmentCenter;
        label.userInteractionEnabled = NO;
        [container addSubview:label];
        [tickLabels addObject:label];
    }
    _vibrationTickLabels = tickLabels;
    [self layoutVibrationTickLabels];
}

- (void)layoutVibrationTickLabels {
    if (_vibrationTickLabels.count == 0) return;
    UIView *container = _vibrationSlider.superview;
    if (!container) return;
    CGRect trackRect = [_vibrationSlider trackRectForBounds:_vibrationSlider.bounds];
    CGFloat minX = 16.0;
    CGFloat maxX = CGRectGetWidth(container.bounds) - 16.0;
    CGFloat labelTop = CGRectGetMaxY(_vibrationSlider.frame) + 2.0;
    for (NSInteger i = 0; i < (NSInteger)_vibrationTickLabels.count; i++) {
        UILabel *label = _vibrationTickLabels[i];
        CGRect thumbRect = [_vibrationSlider thumbRectForBounds:_vibrationSlider.bounds trackRect:trackRect value:(float)(i + 1)];
        CGPoint center = [_vibrationSlider convertPoint:CGPointMake(CGRectGetMidX(thumbRect), 0) toView:container];
        [label sizeToFit];
        CGFloat width = CGRectGetWidth(label.bounds);
        CGFloat centerX = center.x;
        if (width <= maxX - minX) {
            centerX = MIN(MAX(centerX, minX + width / 2.0), maxX - width / 2.0);
        }
        label.frame = CGRectMake(centerX - width / 2.0, labelTop, width, CGRectGetHeight(label.bounds));
    }
}

- (void)setupCursorSettings {
    YYIKBSettingModel *setting = [[YYILocalStorageManager share] inputSetting];
    _cursorSwitchButton.on = setting.spaceSwipeMoveCursor;
    _cursorSwitchButton.onTintColor = [UIColor yyi_accentColor];
    _cursorSpeedSlider.minimumValue = 1;
    _cursorSpeedSlider.maximumValue = 50;
    NSInteger speed = setting.spaceSwipeMoveCursorSpeed > 0 ? setting.spaceSwipeMoveCursorSpeed : 10;
    _cursorSpeedSlider.value = speed;
    _cursorSpeedSlider.minimumTrackTintColor = [UIColor yyi_accentColor];
    _cursorSpeedSlider.maximumTrackTintColor = [UIColor yyi_trackColor];
    _cursorSpeedSlider.enabled = _cursorSwitchButton.isOn;
    _cursorSpeedLabel.text = [NSString stringWithFormat:@"%ld", (long)speed];
}


- (void)updateViewConstraints {
    [super updateViewConstraints];
    [self.fontSizeSlider layoutIfNeeded];
    _cursorCenterX.constant = CGRectGetWidth(_fontSizeSlider.bounds) / _fontSizeSlider.count * _fontSizeSlider.value;
}
- (IBAction)volumeSwitchValueChanged:(id)sender {
    [YYILocalStorageManager share].keyPressSoundEnable = _volumeSwitchButton.isOn;
    _volumeSlider.enabled = _volumeSwitchButton.isOn;
    if (_volumeSwitchButton.isOn) {
        [[YYIKeyboardFeedbackManager share] playEffect:YYIKeySoundEffectStandard];
    }
}

- (IBAction)volumeSliderValueChanged:(id)sender {
    NSInteger volume = (NSInteger)lroundf(_volumeSlider.value);
    volume = MIN(MAX(volume, 0), 100);
    [YYILocalStorageManager share].keyPressSoundLevel = volume;
    if (!_volumeSlider.isTracking) {
        _volumeSlider.value = volume;
    }
}

- (void)volumeSliderTouchUp:(id)sender {
    if (_volumeSwitchButton.isOn) {
        [[YYIKeyboardFeedbackManager share] playEffect:YYIKeySoundEffectStandard];
    }
}

- (IBAction)vibrationSwitchValueChanged:(id)sender {
    [YYILocalStorageManager share].keyPressVibrationEnable = _vibrationSwitchButton.isOn;
    _vibrationSlider.enabled = _vibrationSwitchButton.isOn;
    if (_vibrationSwitchButton.isOn) {
        [[YYIKeyboardFeedbackManager share] vibrate];
    }
}

- (IBAction)vibrationSliderValueChanged:(id)sender {
    NSInteger level = (NSInteger)lroundf(_vibrationSlider.value);
    level = MIN(MAX(level, 1), 6);
    _vibrationSlider.value = level;
    [YYILocalStorageManager share].keyPressVibrationLevel = level;
}

- (void)vibrationSliderTouchUp:(id)sender {
    NSInteger level = [YYILocalStorageManager share].keyPressVibrationLevel;
    if (level != _lastPreviewVibrationLevel) {
        _lastPreviewVibrationLevel = level;
        [[YYIKeyboardFeedbackManager share] vibrate];
    }
}

- (IBAction)cursorSwitchValueChanged:(id)sender {
    YYIKBSettingModel *setting = [[YYILocalStorageManager share] inputSetting];
    setting.spaceSwipeMoveCursor = _cursorSwitchButton.isOn;
    [[YYILocalStorageManager share] saveInputSetting:setting];
    _cursorSpeedSlider.enabled = _cursorSwitchButton.isOn;
}

- (IBAction)cursorSpeedSliderValueChanged:(id)sender {
    NSInteger speed = (NSInteger)lroundf(_cursorSpeedSlider.value);
    _cursorSpeedLabel.text = [NSString stringWithFormat:@"%ld", (long)speed];
    if (!_cursorSpeedSlider.isTracking) {
        _cursorSpeedSlider.value = speed;
        YYIKBSettingModel *setting = [[YYILocalStorageManager share] inputSetting];
        setting.spaceSwipeMoveCursorSpeed = speed;
        [[YYILocalStorageManager share] saveInputSetting:setting];
    }
}

- (void)fontSizeSliderValueChanged:(NSInteger)value {
    if (value < _fontSizeArray.count) {
        [YYILocalStorageManager share].candidateFontSize = [_fontSizeArray[value] floatValue];
        _exampleLabel.font = [UIFont systemFontOfSize:[YYILocalStorageManager share].candidateFontSize];
        
        _cursorCenterX.constant = CGRectGetWidth(_fontSizeSlider.bounds) / _fontSizeSlider.count * _fontSizeSlider.value;
        _fontSizeLabel.text = _fontSizeTitleArray[_fontSizeSlider.value];
    }
}

/*
 #pragma mark - Navigation

   // In a storyboard-based application, you will often want to do a little preparation before navigation
   - (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
    // Get the new view controller using [segue destinationViewController].
    // Pass the selected object to the new view controller.
   }
 */

@end
