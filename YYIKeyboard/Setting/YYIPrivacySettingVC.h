//
//  YYIPrivacySettingVC.h
//  YYIKeyboard
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// 设置根列表也用这个单元格：标题 + 描述两行
@interface YYIPrivacySettingCell : UITableViewCell

- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail showsCheckmark:(BOOL)showsCheckmark;
- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail accessoryType:(UITableViewCellAccessoryType)accessoryType;

@end

@interface YYIPrivacySettingVC : UIViewController
@end

NS_ASSUME_NONNULL_END
