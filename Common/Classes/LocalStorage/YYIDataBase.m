//
//  YYIDataBase.m
//  Common
//

#import "YYIDataBase.h"
#import "YYIPasteboardStorageModel.h"
#import <sqlite3.h>

@interface YYIDataBase () {
    sqlite3 *_db;
}

@end

@implementation YYIDataBase

- (instancetype)initWithPath:(NSString *)path {
    if (self = [super init]) {
        [[NSFileManager defaultManager] createDirectoryAtPath:[path stringByDeletingLastPathComponent]
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:nil];
        int result = sqlite3_open_v2(path.fileSystemRepresentation,
                                     &_db,
                                     SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX,
                                     NULL);
        if (result != SQLITE_OK) {
            if (_db) {
                sqlite3_close(_db);
                _db = NULL;
            }
            return nil;
        }
        sqlite3_busy_timeout(_db, 1000);
        sqlite3_exec(_db, "PRAGMA journal_mode=WAL;", NULL, NULL, NULL);
    }
    return self;
}

- (void)dealloc {
    if (_db) {
        sqlite3_close(_db);
        _db = NULL;
    }
}

- (BOOL)createPasteboardTableIfNeeded {
    static const char *sql =
        "CREATE TABLE IF NOT EXISTS pasteboard("
        "content TEXT PRIMARY KEY,"
        "createTime REAL,"
        "modifiedTime REAL);"
        "CREATE INDEX IF NOT EXISTS pasteboard_index ON pasteboard(createTime);";
    return _db && sqlite3_exec(_db, sql, NULL, NULL, NULL) == SQLITE_OK;
}

- (BOOL)savePasteboardContent:(NSString *)content
                   createTime:(NSDate *)createTime
                 modifiedTime:(NSDate *)modifiedTime {
    if (_db == NULL || content.length == 0) {
        return NO;
    }
    static const char *sql = "INSERT OR REPLACE INTO pasteboard(content, createTime, modifiedTime) VALUES(?, ?, ?);";
    sqlite3_stmt *statement = NULL;
    if (sqlite3_prepare_v2(_db, sql, -1, &statement, NULL) != SQLITE_OK) {
        return NO;
    }
    sqlite3_bind_text(statement, 1, content.UTF8String, -1, SQLITE_TRANSIENT);
    sqlite3_bind_double(statement, 2, createTime.timeIntervalSince1970);
    sqlite3_bind_double(statement, 3, modifiedTime.timeIntervalSince1970);
    BOOL success = sqlite3_step(statement) == SQLITE_DONE;
    sqlite3_finalize(statement);
    return success;
}

- (NSArray<YYIPasteboardStorageModel *> *)queryPasteboardHistoryWithLimit:(NSInteger)limit {
    if (_db == NULL || limit <= 0) {
        return @[];
    }
    static const char *sql = "SELECT content, createTime, modifiedTime FROM pasteboard ORDER BY modifiedTime DESC LIMIT ?;";
    sqlite3_stmt *statement = NULL;
    if (sqlite3_prepare_v2(_db, sql, -1, &statement, NULL) != SQLITE_OK) {
        return @[];
    }
    sqlite3_bind_int64(statement, 1, (sqlite3_int64)limit);
    NSMutableArray<YYIPasteboardStorageModel *> *items = [NSMutableArray array];
    while (sqlite3_step(statement) == SQLITE_ROW) {
        const unsigned char *bytes = sqlite3_column_text(statement, 0);
        if (bytes == NULL) {
            continue;
        }
        NSString *content = [[NSString alloc] initWithBytes:bytes
                                                     length:(NSUInteger)sqlite3_column_bytes(statement, 0)
                                                   encoding:NSUTF8StringEncoding];
        if (content == nil) {
            continue;
        }
        YYIPasteboardStorageModel *model = [YYIPasteboardStorageModel new];
        model.content = content;
        model.createTime = [NSDate dateWithTimeIntervalSince1970:sqlite3_column_double(statement, 1)];
        model.modifiedTime = [NSDate dateWithTimeIntervalSince1970:sqlite3_column_double(statement, 2)];
        [items addObject:model];
    }
    sqlite3_finalize(statement);
    return items;
}

- (BOOL)deletePasteboardContents:(NSArray<NSString *> *)contents {
    if (_db == NULL) {
        return NO;
    }
    if (contents.count == 0) {
        return YES;
    }
    NSMutableArray<NSString *> *placeholders = [NSMutableArray arrayWithCapacity:contents.count];
    for (NSUInteger i = 0; i < contents.count; i++) {
        [placeholders addObject:@"?"];
    }
    NSString *sql = [NSString stringWithFormat:@"DELETE FROM pasteboard WHERE content IN (%@);",
                                               [placeholders componentsJoinedByString:@","]];
    sqlite3_stmt *statement = NULL;
    if (sqlite3_prepare_v2(_db, sql.UTF8String, -1, &statement, NULL) != SQLITE_OK) {
        return NO;
    }
    for (NSUInteger i = 0; i < contents.count; i++) {
        sqlite3_bind_text(statement, (int)(i + 1), contents[i].UTF8String, -1, SQLITE_TRANSIENT);
    }
    BOOL success = sqlite3_step(statement) == SQLITE_DONE;
    sqlite3_finalize(statement);
    return success;
}

- (BOOL)clearPasteboardHistory {
    static const char *sql = "DELETE FROM pasteboard;";
    return _db && sqlite3_exec(_db, sql, NULL, NULL, NULL) == SQLITE_OK;
}

@end
