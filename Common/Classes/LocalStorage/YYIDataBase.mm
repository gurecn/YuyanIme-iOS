//
//  YYIDataBase.m
//  Common
//
//

#import "YYIDataBase.h"


@interface YYIDataBase (){
    WCTDatabase *_database;
}

@end

@implementation YYIDataBase

- (instancetype)initWithPath:(NSString *)path {
    if (self = [super init]) {
        _database = [[WCTDatabase alloc] initWithPath:path];
    }
    return self;
}

- (BOOL)createTableAndIndexesOfName:(NSString *)tableName withClass:(Class)cls {
    return [_database createTableAndIndexesOfName:tableName withClass:cls];
}

- (BOOL)insertOrReplaceObject:(WCTObject *)object into:(NSString *)tableName {
    return [_database insertOrReplaceObject:object into:tableName];
}

- (BOOL)deleteObjectsFromTable:(NSString *)tableName
                         where:(const WCTCondition &)condition {
    return [_database deleteObjectsFromTable:tableName where:condition];
}

- (BOOL)deleteAllObjectsFromTable:(NSString *)tableName {
    return [_database deleteAllObjectsFromTable:tableName];
}

- (NSArray *)getObjectsOfClass:(Class)cls
                     fromTable:(NSString *)tableName
                       orderBy:(const WCTOrderByList &)orderList
                         limit:(const WCTLimit &)limit {
    return [_database getObjectsOfClass:cls
                              fromTable:tableName
                                orderBy:orderList
                                  limit:limit];
}

@end
