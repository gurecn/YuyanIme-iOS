//
//  YYIInputView+Keyboard.h
//  Keyboard
//
//

#import "YYIInputView.h"
#import "YYICandidateWordsDelegate.h"

@interface YYIInputView (Keyboard)<YYIKeyboardViewDelegate,YYICandidateWordsDelegate>
- (void)setupKeyboard:(YYIKeyboardView *)keyboardView;
@end


