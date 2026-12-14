//
//  YYIKeyboardSettingCell.m
//  Keyboard
//
//

#import "YYIKeyboardSettingCell.h"
#import "UIColor+YYIColor.h"

@implementation YYIKeyboardSettingCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.titleLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#878787" darkHexString:@"#A7A7AD"];
}

@end
