//
//  YYISymbolsModel.h
//  YYIKeyboard
//
//

#import <Foundation/Foundation.h>
#import "YYIKeyActionEnum.h"



//按钮实体类
@interface YYISymbolsModel : NSObject


@property (nonatomic, assign) YYIKeyAction keyAction;  /**< 按键类型 */

@property (nonatomic, copy) NSString *symbol;//!<默认输入法按钮的值（默认是大写）
@property (nonatomic, assign) BOOL isFullWidth; //!<是否为全角符号
@property (nonatomic, copy) NSString *subSymbol;//!<默认值上边的副值，一般都是符号或者数字，只存在输入按钮上，功能按钮上是没有的
@property (nonatomic, copy) NSString *code;//!<引擎键值
@property (nonatomic, copy) NSString *inputKey;//!<送入引擎的按键字符串（九键默认用 subSymbol 的数字映射）
@property (nonatomic, copy) NSString *mnemonic;//!<按键下方的助记提示（双拼/乱序17）


@property (nonatomic, copy) NSString *chars;//!<长按时显示的字符
@property (nonatomic, copy) NSString *codeChars;//!<长按时显示的字符code
@property (nonatomic, assign) NSInteger charsAligment;//!<长按气泡对齐方式

@property (nonatomic, copy) NSString *imageName;//!<图片名字
@property (nonatomic, copy) NSString *highlightedImageName;//!<高亮图片名字

@property (nonatomic, assign) NSInteger displayType;//!<按钮类型 0是普通输入的按钮  1是功能按钮



// 默认是20
@property (nonatomic, assign) float fontSize;
@end

//九宫格中文实体类
@interface YYINineChineseModel : NSObject
@property (nonatomic, strong) NSArray<YYISymbolsModel *> *punctuations;//!<标点符号
@property (nonatomic, strong) NSArray<YYISymbolsModel *> *inputs;//!<输入按钮数组
@property (nonatomic, strong) NSArray<YYISymbolsModel *> *rightKeys;//!<右边数组
@property (nonatomic, strong) NSArray<YYISymbolsModel *> *bottomKeys;//!<下边数组

@end


//九宫格数字实体类
@interface YYINineNumberModel : NSObject

@property (nonatomic, strong) NSArray<YYISymbolsModel *> *punctuations;//!<标点符号
@property (nonatomic, strong) NSArray<YYISymbolsModel *> *inputs;//!<输入按钮数组
@property (nonatomic, strong) NSArray<YYISymbolsModel *> *rightKeys;//!<右边数组
@property (nonatomic, strong) NSArray<YYISymbolsModel *> *bottomKeys;//!<下边数组

@end

//特殊符号实体类(类型)
@interface YYISpecialSymbolTypeModel : NSObject

@property (nonatomic, copy) NSString *type;
@property (nonatomic, copy) NSString *kbType;
@property (nonatomic, copy) NSString *symbols;
@property (nonatomic, strong) NSArray<NSString *> *symbolArrays;

@end


//emoji实体类
@interface YYIEmojiTypeModel : NSObject

@property (nonatomic, copy) NSString *type;

@property (nonatomic, strong) NSArray<NSString *> *symbols;

@end


