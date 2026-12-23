//
//  YYIInputView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>
#import "YYIKeyActionEnum.h"
#import "YYIKeyboardOperationEnum.h"
#import "YYIKeyboardContainer.h"

@class YYIKeyboardView;
@class YYIOperationViewController;

@class YYICandidateWordsView;
@class YYIKeyboardContainer;
@class YYIBubbleView;
@class YYIStatusBarView;
@class YYIInputViewToolBar;

extern CGFloat const kTopTipbarHeight;
extern CGFloat const kToolBarHeight;
extern CGFloat const kKeyboardHeight;

/// 任意按键按下时发出，用于收起单手悬浮按钮
extern NSString *const YYIKeyboardKeyTouchBeganNotification;


/// 输入法界面
/// 包括输入预览区域、候选词区、键盘区
/// 直接产出上屏内容或操作
@interface YYIInputView : UIView

@property (nonatomic, weak) UIInputViewController *inputVC;
@property (nonatomic, assign) BOOL needsInputModeSwitchKey;

@property (nonatomic, copy) void (^keyButtonClick)(NSString *text,YYIKeyAction action);
@property (nonatomic, copy) void (^shouldDoAction)(YYIKeyboardOperation action);

@property (nonatomic, strong, readonly) YYIKeyboardView *keyboardView;
@property (nonatomic, strong, readonly) YYIOperationViewController *operationViewController;

/// 键盘输入区
@property (weak, nonatomic) IBOutlet YYIKeyboardContainer *keyboardViewContainer;
/// 候选词
@property (weak, nonatomic) IBOutlet YYICandidateWordsView *candidateWordsView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *candidateHeight;

/// 气泡展示页面
@property (weak, nonatomic) IBOutlet YYIBubbleView *bubbleView;
/// 状态栏
@property (weak, nonatomic) IBOutlet YYIStatusBarView *statusBarView;
/// 工具栏
@property (weak, nonatomic) IBOutlet YYIInputViewToolBar *toolBar;

- (__kindof YYIOperationViewController *)setupOperationViewControllerWithOperation:(YYIKeyboardOperation)operation;

/// 面板切换了 topOffset/contentHeight 后，重新算一次键盘整体高度
- (void)refreshOperationLayout;

/// 当前键盘按键区高度（含用户调整）
- (CGFloat)currentKeyboardHeight;

/// 进入/退出键盘调整模式
- (void)enterKeyboardAdjustMode;
- (void)exitKeyboardAdjustMode;

/// 工具栏菜单定制编辑态开关
- (void)setToolBarMenuEditMode:(BOOL)editMode;
/// 工具栏项目增删或排序后，同步刷新工具栏与设置面板
- (void)reloadMenuCustomState;

/// 单手模式开关（固定态使用独立几何配置）
- (void)setOneHandedEnabled:(BOOL)enabled;
/// 收起单手悬浮按钮
- (void)collapseOneHandedControls;

- (void)reloadAssociateWord:(NSString *)keyword;
@end


