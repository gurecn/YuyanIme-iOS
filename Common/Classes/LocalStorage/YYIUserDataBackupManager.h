//
//  YYIUserDataBackupManager.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, YYIBackupModule) {
    YYIBackupModuleSettings = 0,
    YYIBackupModuleClipboard,
};

typedef NS_ENUM(NSInteger, YYIImportMode) {
    YYIImportModeMerge = 0,
    YYIImportModeOverwrite,
};

FOUNDATION_EXPORT NSErrorDomain const YYIBackupErrorDomain;

typedef NS_ERROR_ENUM(YYIBackupErrorDomain, YYIBackupError) {
    YYIBackupErrorNothingSelected = 1,
    YYIBackupErrorWriteFailed = 3,
    YYIBackupErrorInvalidArchive = 4,
    YYIBackupErrorUnsupportedFormat = 5,
    YYIBackupErrorInvalidMetadata = 6,
    YYIBackupErrorReadFailed = 7,
    YYIBackupErrorEmptyBackup = 8,
};

/// 用户数据导出 / 导入：与 Android 相同的 v2 分模块 zip 格式。
/// 当前只打包主 App 可直接读写的数据（设置、剪贴板历史）。
/// 常用语、自造词与键盘布局存放在键盘扩展沙盒内，待两端数据同步方案统一后再纳入备份。
@interface YYIUserDataBackupManager : NSObject

+ (NSArray<NSNumber *> *)allModules;
/// 默认导出设置
+ (NSArray<NSNumber *> *)defaultExportModules;
/// 默认导入设置
+ (NSArray<NSNumber *> *)defaultImportModules;
+ (NSString *)identifierForModule:(YYIBackupModule)module;
+ (NSString *)titleForModule:(YYIBackupModule)module;
+ (NSString *)detailForModule:(YYIBackupModule)module;

#pragma mark - 导出

+ (NSString *)exportFileNameForDate:(NSDate *)date;

/// 同步打包到 destinationURL，需在后台队列调用
+ (BOOL)exportToURL:(NSURL *)destinationURL
            modules:(NSSet<NSNumber *> *)modules
              error:(NSError * _Nullable * _Nullable)error;

@end

/// 一次备份文件的解析结果与导入入口；只支持 formatVersion = 2
@interface YYIBackupImportSession : NSObject

@property (nonatomic, readonly) NSURL *archiveURL;
@property (nonatomic, readonly) NSInteger formatVersion;
@property (nonatomic, readonly, copy) NSString *packageName;
@property (nonatomic, readonly, copy) NSString *versionName;
/// 毫秒时间戳
@property (nonatomic, readonly) long long exportTime;
/// 备份中实际包含且可导入的模块，按固定模块顺序排列
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *availableModules;

/// 解析并校验 zip 元数据与各模块条目，同步执行
+ (nullable instancetype)inspectURL:(NSURL *)archiveURL
                              error:(NSError * _Nullable * _Nullable)error;

/// 模块条目数：设置按可识别的键数，剪贴板按条目数
- (NSInteger)entryCountForModule:(YYIBackupModule)module;

/// 同步执行导入，需在后台队列调用；设置与剪贴板立即生效
- (BOOL)importModules:(NSSet<NSNumber *> *)modules
                 mode:(YYIImportMode)mode
                error:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
