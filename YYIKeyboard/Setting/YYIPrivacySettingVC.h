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

@end

@interface YYIPrivacySettingVC : YYISettingsPageVC
@end

NS_ASSUME_NONNULL_END
