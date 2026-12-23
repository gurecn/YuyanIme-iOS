//
//  YYIKeyboardSettingCell.m
//  Keyboard
//
//

#import "YYIKeyboardSettingCell.h"
#import "UIColor+YYIColor.h"

static const CGFloat kSettingCellIconSize = 32;

@implementation YYIKeyboardSettingCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.titleLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#878787" darkHexString:@"#A7A7AD"];

    self.badgeButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.badgeButton.hidden = YES;
    self.badgeButton.imageView.contentMode = UIViewContentModeScaleAspectFit;
    [self.badgeButton addTarget:self action:@selector(handleBadgeTap) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.badgeButton];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.badgeButton.isHidden) {
        return;
    }
    // 角标贴在图标右上角，比内容视图里的整宽 imageView 更贴近实际图标
    CGFloat centerX = CGRectGetMidX(self.imageView.frame);
    CGFloat top = CGRectGetMinY(self.imageView.frame);
    self.badgeButton.frame = CGRectMake(centerX + kSettingCellIconSize / 2.0 - 10, top - 2, 20, 20);
}

- (void)handleBadgeTap {
    if (self.badgeTapHandler) {
        self.badgeTapHandler();
    }
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.badgeButton.hidden = YES;
    self.badgeTapHandler = nil;
}

@end
