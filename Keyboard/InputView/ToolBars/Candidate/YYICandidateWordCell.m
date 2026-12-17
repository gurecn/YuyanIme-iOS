//
//  YYICandidateWordCell.m
//  Keyboard
//
//

#import "YYICandidateWordCell.h"
#import "UIColor+YYIColor.h"

@interface YYICandidateWordCell ()
@property (nonatomic, strong) UIView *selectionView;
@end

@implementation YYICandidateWordCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.titleLabel.textColor = [UIColor yyi_textColor];

    _selectionView = [[UIView alloc] init];
    _selectionView.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#E6EEFF" darkHexString:@"#24324D"];
    _selectionView.layer.cornerRadius = 8;
    _selectionView.hidden = YES;
    [self.contentView insertSubview:_selectionView atIndex:0];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.selectionView.frame = UIEdgeInsetsInsetRect(self.contentView.bounds, UIEdgeInsetsMake(4, 4, 4, 4));
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.selectionView.hidden = YES;
}

- (void)setCandidateSelected:(BOOL)selected {
    self.selectionView.hidden = !selected;
}

@end
