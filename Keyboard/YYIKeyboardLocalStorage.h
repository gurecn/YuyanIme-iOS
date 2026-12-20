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

/// 单手模式开关与独立固定态几何：默认右手（偏移 1）、宽度 0.8、高度沿用主键盘默认
@property (nonatomic, assign, getter=isOneHandedEnabled) BOOL oneHandedEnabled;
@property (nonatomic, assign) CGFloat oneHandedKeyboardHeight;
@property (nonatomic, assign) CGFloat oneHandedWidthRatio;
@property (nonatomic, assign) CGFloat oneHandedOffsetXRatio;
/// 把当前几何写入本地存储
- (void)saveGeometry;

/// 粘贴板内容
@property (nonatomic, copy) NSString *lastPasteboardContent;

@end

