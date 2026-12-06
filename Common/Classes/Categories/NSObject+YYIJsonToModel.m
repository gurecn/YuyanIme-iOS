//
//  NSObject+YYIJsonToModel.m
//  Common
//
//

#import "NSObject+YYIJsonToModel.h"
#import "NSObject+MJKeyValue.h"
@implementation NSObject (YYIJsonToModel)
+ (instancetype)yyi_objectWithKeyValues:(id)keyValues {
    return [self mj_objectWithKeyValues:keyValues];
}

+ (NSMutableArray *)yyi_objectArrayWithKeyValuesArray:(id)keyValuesArray {
    return [self mj_objectArrayWithKeyValuesArray:keyValuesArray];
}
- (NSDictionary *)yyi_keyValues {
    return [self mj_keyValues];
}

@end
