//
//  YYIPasteboardCell.m
//  Keyboard
//
//

#import "YYIPasteboardCell.h"
#import "UIColor+YYIColor.h"

@interface YYIPasteboardCell ()
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *contentLabelLeft;
@property (weak, nonatomic) IBOutlet UIView *separatorView;

@end

@implementation YYIPasteboardCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.contentLabel.textColor = [UIColor yyi_textColor];
    self.separatorView.backgroundColor = [UIColor yyi_dividingLineColor];
}

- (void)setIsEditing:(BOOL)isEditing {
    _isEditing = isEditing;
    _contentLabelLeft.constant = _isEditing ? 42 : 12;
    _checkImageView.hidden = !_isEditing;
    
}

@end
