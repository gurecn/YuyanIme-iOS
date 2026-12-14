//
//  YYIHorizontalScrollViewCell.m
//  Keyboard
//
//

#import "YYIHorizontalScrollViewCell.h"
#import "UIColor+YYIColor.h"

@implementation YYIHorizontalScrollViewCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.titleLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#5D5D5D" darkHexString:@"#A7A7AD"];
    self.dividingLine.backgroundColor = [UIColor yyi_dividingLineColor];
}

@end
