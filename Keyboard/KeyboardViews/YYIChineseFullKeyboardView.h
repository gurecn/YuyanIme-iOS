//
//  YYIFullKeyboardView.h
//  Keyboard
//
//

#import "YYIKeyboardView.h"

@interface YYIChineseFullKeyboardView : YYIKeyboardView
- (instancetype)init:(BOOL)needsInputModeSwitchKey;
/// 双拼全键盘，按设置选择双拼方案与按键提示
- (instancetype)initDoublePinyin:(BOOL)needsInputModeSwitchKey;
@end


