//
//  YYISymbolManager.m
//  YYIKeyboard
//
//

#import "YYISymbolManager.h"

#import "YYISymbolsModel.h"
#import "NSObject+YYIJsonToModel.h"

@implementation YYISymbolManager

+ (NSArray *)allChineseKeyboardSymbol:(BOOL)switchKey  {
    NSString *fileName = @"FullChinese";
    if (switchKey) {
        fileName = @"FullChineseWithSwitchKey";
    }
    NSArray *dataArray = [NSArray arrayWithContentsOfFile:[[NSBundle mainBundle] pathForResource:fileName ofType:@"plist"]];
    NSMutableArray *allArray = [NSMutableArray array];
    
    for (NSArray *array in dataArray) {
        NSArray *symbols = [YYISymbolsModel yyi_objectArrayWithKeyValuesArray:array];
        if (symbols) {
            [allArray addObject:symbols];
        }
    }
    
    return allArray;
}

+ (NSArray *)getAllEnglishKeyboardSymbol {
    NSArray *dataArray = [NSArray arrayWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"FullEnglish" ofType:@"plist"]];
    NSMutableArray *allArray = [NSMutableArray array];
    
    for (NSArray *array in dataArray) {
        NSArray *symbols = [YYISymbolsModel yyi_objectArrayWithKeyValuesArray:array];
        if (symbols) {
            [allArray addObject:symbols];
        }
    }
    return allArray;
}

+ (YYINineChineseModel *)nineChineseKeyboardSymbolWithSwitchKey:(BOOL)switchKey {
    NSString *fileName = @"NineChinese";
    if (switchKey) {
        fileName = @"NineChineseWithSwitchKey";
    }
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:fileName ofType:@"plist"]];
    YYINineChineseModel *model = [YYINineChineseModel yyi_objectWithKeyValues:dataDict];
    return model;
}

+ (YYINineNumberModel *)getNineNumberKeyboardSymbol {
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"NineNumber" ofType:@"plist"]];
    YYINineNumberModel *model = [YYINineNumberModel yyi_objectWithKeyValues:dataDict];
    return model;

}

+ (NSArray *)getSpecificSymbol {
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"SpecificSymbol" ofType:@"plist"]];
    NSArray *allArray = [YYISpecialSymbolTypeModel yyi_objectArrayWithKeyValuesArray:dataDict[@"data"]];
    return allArray;
}

+ (NSArray *)getEmojiSymbol {
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"EmojiList" ofType:@"plist"]];
    NSArray *allArray = [YYIEmojiTypeModel yyi_objectArrayWithKeyValuesArray:dataDict[@"data"]];
    return allArray;
}
@end

