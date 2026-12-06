//
//  YYIPasteboardCell.m
//  Keyboard
//
//

#import "YYIPasteboardCell.h"

@interface YYIPasteboardCell ()
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *contentLabelLeft;

@end

@implementation YYIPasteboardCell

- (void)setIsEditing:(BOOL)isEditing {
    _isEditing = isEditing;
    _contentLabelLeft.constant = _isEditing ? 42 : 12;
    _checkImageView.hidden = !_isEditing;
    
}

@end
