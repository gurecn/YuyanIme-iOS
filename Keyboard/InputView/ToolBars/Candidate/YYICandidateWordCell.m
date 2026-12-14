//
//  YYICandidateWordCell.m
//  Keyboard
//
//

#import "YYICandidateWordCell.h"
#import "UIColor+YYIColor.h"

@implementation YYICandidateWordCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.titleLabel.textColor = [UIColor yyi_textColor];
}

@end
