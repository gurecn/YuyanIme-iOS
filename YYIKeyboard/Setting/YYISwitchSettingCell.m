//
//  YYISwitchSettingCell.m
//  YYIKeyboard
//
//

#import "YYISwitchSettingCell.h"

@implementation YYISwitchSettingCell

- (void)awakeFromNib {
    [super awakeFromNib];
    [self.switchButton addTarget:self action:@selector(switchButtonValueChanged:) forControlEvents:UIControlEventValueChanged];
}

- (void)switchButtonValueChanged:(UISwitch *)switchButton {
    if (self.switchButtonValueChanged) {
        self.switchButtonValueChanged(switchButton.isOn, self);
    }
}
@end
