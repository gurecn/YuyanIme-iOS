//
//  YYIKeyboardLocalStorage.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>

typedef NS_ENUM (NSInteger, YYIDefaultKeyboardType) {
    YYIDefaultKeyboardTypeNineZh = 0,
    YYIDefaultKeyboardTypeFullZh,
    YYIDefaultKeyboardTypeFullEn,
    YYIDefaultKeyboardTypeDoublePinyin,
    YYIDefaultKeyboardTypeLx17,
    YYIDefaultKeyboardTypeStroke
};

@interface YYIKeyboardLocalStorage : NSObject

+ (instancetype)share;
/// 键盘类型
@property (nonatomic, assign) NSInteger keyboardType;
@property (nonatomic, assign) NSInteger chineseKeyboardType;

/// 键盘几何：按键区高度（默认 215）、宽度比例（默认 1）、水平偏移比例（-1~1，默认 0）
@property (nonatomic, assign) CGFloat keyboardHeight;
@property (nonatomic, assign) CGFloat keyboardWidthRatio;
@property (nonatomic, assign) CGFloat keyboardOffsetXRatio;
/// 把当前几何写入本地存储
- (void)saveGeometry;

/// 粘贴板内容
@property (nonatomic, copy) NSString *lastPasteboardContent;

@end

