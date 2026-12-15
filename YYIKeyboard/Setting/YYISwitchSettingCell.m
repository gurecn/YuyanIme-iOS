//
//  YYISwitchSettingCell.m
//  YYIKeyboard
//
//

#import "YYISwitchSettingCell.h"
#import "UIColor+YYIColor.h"

@implementation YYISwitchSettingCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.backgroundColor = [UIColor yyi_cardBackgroundColor];
    self.contentView.backgroundColor = [UIColor clearColor];
    self.titleLabel.textColor = [UIColor yyi_textColor];
    self.switchButton.onTintColor = [UIColor yyi_accentColor];
    [self.switchButton addTarget:self action:@selector(switchButtonValueChanged:) forControlEvents:UIControlEventValueChanged];
}

- (void)switchButtonValueChanged:(UISwitch *)switchButton {
    if (self.switchButtonValueChanged) {
        self.switchButtonValueChanged(switchButton.isOn, self);
    }
}
@end
