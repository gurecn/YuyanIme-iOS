//
//  YYISymbolManager.h
//  YYIKeyboard
//
//

#import <Foundation/Foundation.h>

#import "YYISymbolsModel.h"



@interface YYISymbolManager : NSObject

/**
 获取全键盘中文的所有符号
 */
+ (NSArray <NSArray <YYISymbolsModel *>*>*)allChineseKeyboardSymbol:(BOOL)switchKey;

/**
 获取全键盘英文所有符号
 */
+ (NSArray <YYISymbolsModel *>*)getAllEnglishKeyboardSymbol;

/**
 获取九宫格中文实体类
 */
+ (YYINineChineseModel *)nineChineseKeyboardSymbolWithSwitchKey:(BOOL)switchKey;

/**
 获取笔画键盘实体类
 */
+ (YYINineChineseModel *)strokeKeyboardSymbolWithSwitchKey:(BOOL)switchKey;

/**
 获取乱序17键盘实体类
 */
+ (YYINineChineseModel *)lx17KeyboardSymbolWithSwitchKey:(BOOL)switchKey;

/**
 获取九宫格数字实体类
 */
+ (YYINineNumberModel *)getNineNumberKeyboardSymbol;

/**
 获取特殊符号实体类
 */
+ (NSArray <YYISpecialSymbolTypeModel *>*)getSpecificSymbol;

+ (NSArray <YYIEmojiTypeModel *>*)getEmojiSymbol;
@end

