//
//  YYISettingCell.m
//  YYIKeyboard
//
//

#import "YYISettingCell.h"
#import "UIColor+YYIColor.h"

@implementation YYISettingCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.backgroundColor = [UIColor yyi_cardBackgroundColor];
    self.contentView.backgroundColor = [UIColor clearColor];
    self.titleLabel.textColor = [UIColor yyi_textColor];
    self.valueLabel.textColor = [UIColor yyi_detailColor];
    for (UIView *subview in self.contentView.subviews) {
        if ([subview isKindOfClass:[UIImageView class]]) {
            UIImageView *imageView = (UIImageView *)subview;
            imageView.image = [imageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            imageView.tintColor = [UIColor yyi_arrowColor];
        }
    }
}

@end
