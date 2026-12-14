//
//  YYIVerticalScrollViewCell.m
//  Keyboard
//
//

#import "YYIVerticalScrollViewCell.h"
#import "UIColor+YYIColorStandard.h"
#import "UIColor+YYIColor.h"

@implementation YYIVerticalScrollViewCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.titleLabel.textColor = [UIColor yyi_textColor];
    self.titleLabel.highlightedTextColor = [UIColor yyi_textColor];
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];
}

@end
