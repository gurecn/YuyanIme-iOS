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

@interface YYIKeyboardSetting (){
    NSArray *_fontSizeArray;
    NSArray *_fontSizeTitleArray;
    
}
@property (weak, nonatomic) IBOutlet UISwitch *volumeSwitchButton;
@property (weak, nonatomic) IBOutlet UISlider *volumeSlider;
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
    _volumeSwitchButton.on = [YYILocalStorageManager share].isKeyVolumeOn;
    _volumeSwitchButton.onTintColor = [UIColor yyi_accentColor];
    [_volumeSlider setThumbImage:[UIImage imageNamed:@"yyi_slider_thumb_white"] forState:UIControlStateNormal];
    [_volumeSlider setMinimumTrackImage:[UIImage imageNamed:@"yyi_slider_blue"] forState:UIControlStateNormal];
    [_volumeSlider setMaximumTrackImage:[UIImage imageNamed:@"yyi_slider_gary"] forState:UIControlStateNormal];
    
    _volumeSlider.value = [YYILocalStorageManager share].keyVolume;
    _volumeSlider.enabled = [YYILocalStorageManager share].isKeyVolumeOn;

    _fontSizeArray = @[@14, @16, @19, @24, @32];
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

    [YYILocalStorageManager share].isKeyVolumeOn = _volumeSwitchButton.isOn;

    _volumeSlider.enabled = [YYILocalStorageManager share].isKeyVolumeOn;
}

- (IBAction)volumeSliderValueChanged:(id)sender {
    if (!_volumeSlider.isTracking) {
        [YYILocalStorageManager share].keyVolume = _volumeSlider.value;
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
