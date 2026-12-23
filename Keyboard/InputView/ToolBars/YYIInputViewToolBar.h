//
//  YYIInputViewToolBar.h
//  Keyboard
//
//

#import "YYIXibView.h"
#import "YYIKeyboardOperationEnum.h"

@interface YYIInputViewToolBar : YYIXibView
@property (nonatomic, assign) YYIKeyboardOperation currentOpertion;
@property (nonatomic, copy) void (^shouldDoAction)(YYIKeyboardOperation action);
/// 菜单定制编辑态：隐藏语燕按钮，左侧显示返回+标题，工具栏项点击移除、长按拖拽排序
@property (nonatomic, assign, getter=isMenuEditMode) BOOL menuEditMode;
/// 工具栏项目增删或排序后回调，由宿主刷新工具栏与设置面板
@property (nonatomic, copy) void (^menuBarDidChange)(void);
- (void)reloadMenuItems;
- (void)refreshMenuItemsState;
@end

