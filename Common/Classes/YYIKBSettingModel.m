//
//  YYIKBSettingModel.m
//  YYIKeyboard
//
//

#import "YYIKBSettingModel.h"

@implementation YYIKBSettingModel

+ (NSArray<NSString *> *)doublePinyinSchemaIdentifiers {
    return @[@"flypy", @"natural", @"abc", @"mspy", @"sogou", @"ziguang"];
}

+ (NSString *)doublePinyinDisplayNameForSchema:(NSString *)schema {
    if ([schema isEqualToString:@"natural"]) return @"自然码";
    if ([schema isEqualToString:@"abc"]) return @"智能ABC";
    if ([schema isEqualToString:@"mspy"]) return @"微软双拼";
    if ([schema isEqualToString:@"sogou"]) return @"搜狗双拼";
    if ([schema isEqualToString:@"ziguang"]) return @"紫光双拼";
    return @"小鹤双拼";
}

@end
