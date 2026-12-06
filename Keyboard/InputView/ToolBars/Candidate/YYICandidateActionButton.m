//
//  YYICandidateActionButton.m
//  Keyboard
//
//

#import "YYICandidateActionButton.h"
#import "UIColor+YYIColor.h"

@implementation YYICandidateActionButton

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    
    self.backgroundColor = highlighted ? [UIColor yyi_colorWithHexString:@"#EEEEEE"] : [UIColor yyi_colorWithHexString:@"#F7F7F7"];
}

@end
