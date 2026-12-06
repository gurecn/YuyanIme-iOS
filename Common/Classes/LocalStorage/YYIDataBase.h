//
//  YYIDataBase.h
//  Common
//
//

#import <Foundation/Foundation.h>
#import <WCDB/WCDB.h>

NS_ASSUME_NONNULL_BEGIN

/// WCTDatabase 的薄封装，只暴露剪贴板历史实际用到的几个方法
@interface YYIDataBase : NSObject

- (instancetype)initWithPath:(NSString *)path;

- (BOOL)createTableAndIndexesOfName:(NSString *)tableName withClass:(Class<WCTTableCoding>)cls;

- (BOOL)insertOrReplaceObject:(WCTObject *)object into:(NSString *)tableName;

- (BOOL)deleteObjectsFromTable:(NSString *)tableName
                         where:(const WCTCondition &)condition;

- (BOOL)deleteAllObjectsFromTable:(NSString *)tableName;

- (NSArray /* <WCTObject*> */ *)getObjectsOfClass:(Class)cls
                                        fromTable:(NSString *)tableName
                                          orderBy:(const WCTOrderByList &)orderList
                                            limit:(const WCTLimit &)limit;

@end

NS_ASSUME_NONNULL_END
