//
//  YYIKeyboardOperationView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>
#import "YYIKeyboardOperationEnum.h"

@class YYIOperationViewController;

extern CGFloat const kTopTipbarHeight;
extern CGFloat const kToolBarHeight;
extern CGFloat const kKeyboardHeight;

@protocol YYIOperationDelegate <NSObject>

- (void)operationView:(YYIOperationViewController *)operationView shouldDoAction:(YYIKeyboardOperation)action;
- (void)operationView:(YYIOperationViewController *)operationView confirmText:(NSString *)confirmText;
@end

@interface YYIOperationViewController : UIViewController

@property (nonatomic, copy) NSDictionary *param;

@property (nonatomic, weak) id<YYIOperationDelegate>delegate;

@property (nonatomic, weak) UIView *hostView;

@property (nonatomic, assign) YYIKeyboardOperation operation;

@property (nonatomic, assign, readonly) CGFloat topOffset;

@property (nonatomic, assign, readonly) CGFloat contentHeight;

@property (nonatomic, assign) CGFloat maxHeight;

@property (nonatomic, assign) BOOL isFullScreen;

@property (nonatomic, assign) BOOL needsInputModeSwitchKey;

/// 面板内自托管输入：为 YES 时键盘的上屏/退格改投到面板，不写进宿主输入框
@property (nonatomic, assign, readonly) BOOL isLocalTextEditing;
- (void)insertLocalText:(NSString *)text;
- (void)deleteLocalText;
- (void)submitLocalText;
/// 引擎当前拼写串（未上屏），编码字段靠它实时取到按下的键
- (void)updateComposingText:(NSString *)text;

+ (__kindof YYIOperationViewController *)viewControllerWithOperation:(YYIKeyboardOperation)operation;

@end



