//
//  YYIDataBase.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class YYIPasteboardStorageModel;

/// 剪贴板历史的 SQLite 存储，App 与键盘扩展共用同一个数据库文件
@interface YYIDataBase : NSObject

- (nullable instancetype)initWithPath:(NSString *)path;
- (instancetype)init NS_UNAVAILABLE;

- (BOOL)createPasteboardTableIfNeeded;

- (BOOL)savePasteboardContent:(NSString *)content
                   createTime:(NSDate *)createTime
                 modifiedTime:(NSDate *)modifiedTime;

- (NSArray<YYIPasteboardStorageModel *> *)queryPasteboardHistoryWithLimit:(NSInteger)limit;

- (BOOL)deletePasteboardContents:(NSArray<NSString *> *)contents;

- (BOOL)clearPasteboardHistory;

@end

NS_ASSUME_NONNULL_END
