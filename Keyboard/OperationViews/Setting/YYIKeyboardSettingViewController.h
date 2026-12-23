//
//  YYIKeyboardSettingView.h
//  Keyboard
//
//

#import "YYIOperationViewController.h"



@interface YYIKeyboardSettingViewController : YYIOperationViewController
/// 进入菜单定制编辑态（设置面板与工具栏同时进入编辑）
- (void)enterMenuEditMode;
/// 刷新菜单顺序与工具栏归属状态（工具栏增删后同步）
- (void)reloadMenuState;

@end

