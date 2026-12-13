//
//  YYINineKeyboardView.h
//  Keyboard
//
//

#import "YYIKeyboardView.h"

@interface YYIChineseNineKeyboardView : YYIKeyboardView
- (instancetype)init:(BOOL)needsInputModeSwitchKey;
/// 九键中文 / 笔画 / 乱序17 共用同一套视图
- (instancetype)initWithKeyboardType:(YYIKeyboardType)type needsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey;
@end

