//
//  YYIPrivacySettingVC.h
//  YYIKeyboard
//

#import <UIKit/UIKit.h>
#import "YYISettingsUI.h"

NS_ASSUME_NONNULL_BEGIN

/// 导出/导入页的模块单元格：标题 + 描述两行
@interface YYIPrivacySettingCell : UITableViewCell

- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail showsCheckmark:(BOOL)showsCheckmark;
- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail accessoryType:(UITableViewCellAccessoryType)accessoryType;
/// enabled 为 NO 时整行置灰且不可选中
- (void)configureWithTitle:(NSString *)title detail:(NSString *)detail accessoryType:(UITableViewCellAccessoryType)accessoryType enabled:(BOOL)enabled;

@end

@interface YYIPrivacySettingVC : YYISettingsPageVC
@end

NS_ASSUME_NONNULL_END
