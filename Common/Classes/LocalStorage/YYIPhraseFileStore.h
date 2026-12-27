//
//  YYIPhraseFileStore.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSErrorDomain const YYIPhraseFileStoreErrorDomain;

typedef NS_ERROR_ENUM(YYIPhraseFileStoreErrorDomain, YYIPhraseFileStoreError) {
    YYIPhraseFileStoreErrorReadFailed = 1,
    YYIPhraseFileStoreErrorWriteFailed = 2,
};

/// 一条常用语，字段与引擎 PhraseStore / YYIPhrase 对应
@interface YYIPhraseFileEntry : NSObject
@property (nonatomic, copy) NSString *content;
@property (nonatomic, copy) NSArray<NSString *> *codes;
@property (nonatomic, assign) BOOL keep;
/// 毫秒时间戳
@property (nonatomic, assign) long long updatedAt;
@end

/// 宿主侧常用语读写门面：纯 Foundation TSV，读写引擎的 yuyan_phrases.txt，
/// 不依赖 YYIRime，只编进主 App target；键盘扩展仍走 YYIPhraseStore。
@interface YYIPhraseFileStore : NSObject

/// App Group 用户数据目录下的 yuyan_phrases.txt；共享容器不可用时返回 nil
+ (nullable NSString *)defaultFilePath;

/// 解析引擎 TSV（codes<TAB>keep<TAB>updated_at<TAB>content），规则与 HarmonyOS 一致
+ (NSArray<YYIPhraseFileEntry *> *)entriesFromText:(NSString *)text;

/// 编码成引擎 TSV，含头部注释
+ (NSString *)textFromEntries:(NSArray<YYIPhraseFileEntry *> *)entries;

/// 读取常用语文件；文件不存在返回空数组，读取失败返回 nil 并带出 error
+ (nullable NSArray<YYIPhraseFileEntry *> *)readEntriesAtPath:(NSString *)path
                                                        error:(NSError * _Nullable * _Nullable)error;

/// 原子写入：先写 .tmp 再改名；失败返回 NO
+ (BOOL)writeEntries:(NSArray<YYIPhraseFileEntry *> *)entries
              toPath:(NSString *)path
               error:(NSError * _Nullable * _Nullable)error;

/// 按 HarmonyOS validPhrases 规则校验：内容去空白后非空且按内容去重，
/// codes 去空白转小写后至少一条，updatedAt 非正数时取当前时间
+ (NSArray<YYIPhraseFileEntry *> *)normalizedEntries:(NSArray<YYIPhraseFileEntry *> *)entries;

/// 导入写入，与 HarmonyOS applyPhrases 一致：overwrite 为 YES 时以入参为准；
/// 为 NO 时按内容去重追加且保留本机已有条目。返回写入条数，失败返回 -1 并带出 error
+ (NSInteger)applyEntries:(NSArray<YYIPhraseFileEntry *> *)entries
                   toPath:(NSString *)path
                overwrite:(BOOL)overwrite
                    error:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
