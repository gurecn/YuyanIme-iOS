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
@end

