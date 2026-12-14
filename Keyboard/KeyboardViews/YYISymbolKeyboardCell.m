//
//  YYISymbolKeyboardCell.m
//  Keyboard
//
//

#import "YYISymbolKeyboardCell.h"
#import "UIColor+YYIColor.h"

@implementation YYISymbolKeyboardCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.titleLabel.textColor = [UIColor yyi_textColor];
}

@end
