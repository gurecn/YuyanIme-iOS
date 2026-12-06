//
//  YYIKeyboardLocalStorage.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>

typedef NS_ENUM (NSInteger, YYIDefaultKeyboardType) {
    YYIDefaultKeyboardTypeNineZh = 0,
    YYIDefaultKeyboardTypeFullZh,
    YYIDefaultKeyboardTypeFullEn
};

@interface YYIKeyboardLocalStorage : NSObject

+ (instancetype)share;
/// 键盘类型
@property (nonatomic, assign) NSInteger keyboardType;
@property (nonatomic, assign) NSInteger chineseKeyboardType;

/// 粘贴板内容
@property (nonatomic, copy) NSString *lastPasteboardContent;

@end

