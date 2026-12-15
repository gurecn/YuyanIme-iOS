//
//  YYIKeyboardSetting.m
//  YYIKeyboard
//
//

#import "YYIKeyboardSetting.h"
#import "YYILocalStorageManager.h"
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

    _fontSizeArray = @[@17, @18, @19, @20, @21];
    _fontSizeTitleArray = @[@"小", @"偏小", @"标准", @"偏大", @"大"];
    
    NSInteger fontSize = [YYILocalStorageManager share].candidateFontSize;
    _exampleLabel.font = [UIFont systemFontOfSize:[YYILocalStorageManager share].candidateFontSize];
    _fontSizeSlider.value = [_fontSizeArray indexOfObject:@(fontSize)];
    _fontSizeSlider.minimumTrackTintColor = [UIColor yyi_accentColor];
    _fontSizeSlider.maximumTrackTintColor = [UIColor yyi_trackColor];
    __weak typeof(self)wSelf = self;
    _fontSizeSlider.valueDidChanged = ^(NSInteger value) {
        [wSelf fontSizeSliderValueChanged:value];
    };
    _fontSizeLabel.text = _fontSizeTitleArray[_fontSizeSlider.value];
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
