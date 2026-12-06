//
//  YYISymbolsModel.m
//  YYIKeyboard
//
//

#import "YYISymbolsModel.h"

#pragma mark - YYISymbolsModel


#pragma mark - SymbolsModel
@implementation YYISymbolsModel

@end

#pragma mark - YYINineChineseModel
@implementation YYINineChineseModel

+ (NSDictionary *)mj_objectClassInArray {

    return @{
               @"inputs": [YYISymbolsModel class],
               @"punctuations": [YYISymbolsModel class],
               @"rightKeys": [YYISymbolsModel class],
               @"bottomKeys": [YYISymbolsModel class]
    };
}

@end

#pragma mark - YYINineNumberModel
@implementation YYINineNumberModel

+ (NSDictionary *)mj_objectClassInArray {

    return @{
               @"inputs": [YYISymbolsModel class],
               @"punctuations": [YYISymbolsModel class],
               @"rightKeys": [YYISymbolsModel class],
               @"bottomKeys": [YYISymbolsModel class]
    };
}

@end

#pragma mark - YYISpecialSymbolTypeModel
@implementation YYISpecialSymbolTypeModel

+ (NSDictionary *)mj_objectClassInArray {
    return @{@"symbolArrays": [NSString class]};
}

- (NSArray <NSString *> *)symbolArrays {
    if (_symbolArrays.count == 0) {
        NSArray *symbols = [self.symbols componentsSeparatedByString:@" "];
        return symbols;
    }
    return _symbolArrays;
}

@end



@implementation YYIEmojiTypeModel


@end
