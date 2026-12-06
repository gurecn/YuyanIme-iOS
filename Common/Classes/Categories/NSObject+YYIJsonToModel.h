//
//  NSObject+YYIJsonToModel.h
//  Common
//
//

#import <Foundation/Foundation.h>



@interface NSObject (YYIJsonToModel)
/**
 *  通过字典来创建一个模型
 *  @param keyValues 字典(可以是NSDictionary、NSData、NSString)
 *  @return 新建的对象
 */
+ (instancetype)yyi_objectWithKeyValues:(id)keyValues;

/**
 *  通过字典数组来创建一个模型数组
 *  @param keyValuesArray 字典数组(可以是NSDictionary、NSData、NSString)
 *  @return 模型数组
 */
+ (NSMutableArray *)yyi_objectArrayWithKeyValuesArray:(id)keyValuesArray;

/**
 *  将模型转成字典
 *  @return 字典
 */
- (NSDictionary *)yyi_keyValues;

@end


