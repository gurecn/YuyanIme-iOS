//
//  YYIInputView+Keyboard.h
//  Keyboard
//
//

#import "YYIInputView.h"
#import "YYICandidateWordsDelegate.h"

@interface YYIInputView (Keyboard)<YYIKeyboardViewDelegate,YYICandidateWordsDelegate>
- (void)setupKeyboard:(YYIKeyboardView *)keyboardView;
// 键盘内居中浮层提示，短暂显示后自动消失
- (void)yyi_showToast:(NSString *)text;
@end


