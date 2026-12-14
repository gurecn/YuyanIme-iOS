//
//  YYIShortcutPhraseCell.m
//  Keyboard
//
//

#import "YYIShortcutPhraseCell.h"
#import "UIColor+YYIColor.h"

@interface YYIShortcutPhraseCell ()
@property (weak, nonatomic) IBOutlet UIView *separatorView;
@end

@implementation YYIShortcutPhraseCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.contentLabel.textColor = [UIColor yyi_textColor];
    self.separatorView.backgroundColor = [UIColor yyi_dividingLineColor];
}

@end
