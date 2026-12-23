//
//  YYIKeyboardSettingCell.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>

@interface YYIKeyboardSettingCell : UICollectionViewCell
@property (weak, nonatomic) IBOutlet UIImageView *imageView;
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;
/// 定制编辑态右上角的加/减角标
@property (nonatomic, strong) UIButton *badgeButton;
@property (nonatomic, copy) void (^badgeTapHandler)(void);

@end
