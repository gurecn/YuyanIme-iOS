//
//  YYICandidateActionButton.m
//  Keyboard
//
//

#import "YYICandidateActionButton.h"
#import "UIColor+YYIColor.h"

@implementation YYICandidateActionButton

- (void)awakeFromNib {
    [super awakeFromNib];
    self.backgroundColor = [UIColor yyi_grayColor];
    [self setTitleColor:[UIColor yyi_textColor] forState:UIControlStateNormal];
    self.tintColor = [UIColor yyi_textColor];
    UIImage *image = [self imageForState:UIControlStateNormal];
    if (image) {
        [self setImage:[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    
    self.backgroundColor = highlighted ? [UIColor yyi_colorWithLightHexString:@"#EEEEEE" darkHexString:@"#3A3A3C"] : [UIColor yyi_grayColor];
}

@end
