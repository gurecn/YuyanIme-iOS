//
//  YYIUserDataBackupManager.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, YYIBackupModule) {
    YYIBackupModuleSettings = 0,
    YYIBackupModulePhrases,
    YYIBackupModuleUserDict,
    YYIBackupModuleKeyboardLayout,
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
    YYIBackupErrorEngineBusy = 9,
    YYIBackupErrorFullAccessRequired = 10,
};

/// 用户数据导出 / 导入：与 Android / HarmonyOS 相同的 v2 分模块 zip 格式。
/// 模块：设置、常用语（共享 yuyan_phrases.txt）、自造词（rimeUserDataPath 下整套 .userdb 目录）、
/// 键盘布局与大小（YYIKeyboardLocalStorage 的布局枚举、几何与单手配置）、剪贴板历史。
/// 常用语与自造词由键盘扩展引擎持有，读写前用 YYIUserDataLockProbe 探锁，占用时拒绝。
@interface YYIUserDataBackupManager : NSObject

+ (NSArray<NSNumber *> *)allModules;
/// 默认导出设置、常用语、自造词与键盘布局（剪贴板默认不导出）
+ (NSArray<NSNumber *> *)defaultExportModules;
/// 默认导入设置、常用语、自造词与键盘布局（剪贴板默认不导入）
+ (NSArray<NSNumber *> *)defaultImportModules;
+ (NSString *)identifierForModule:(YYIBackupModule)module;
+ (NSString *)titleForModule:(YYIBackupModule)module;
+ (NSString *)detailForModule:(YYIBackupModule)module;

/// 未开启「允许完全访问」时需要门禁的模块：常用语、自造词、键盘布局、剪贴板；设置模块始终可用
+ (NSArray<NSNumber *> *)fullAccessRequiredModules;
+ (BOOL)requiresFullAccessForModule:(YYIBackupModule)module;
/// 键盘扩展最近一次同步到共享容器的「允许完全访问」状态；从未同步或标记被删时返回 NO
+ (BOOL)hasBackupFullAccess;
/// 未授权时模块置灰的说明文案
+ (NSString *)fullAccessRequiredReason;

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

/// 模块条目数：设置按可识别的键数，常用语按有效条目数，自造词按方案目录数，
/// 键盘布局按 1 项（有任一可识别字段），剪贴板按条目数
- (NSInteger)entryCountForModule:(YYIBackupModule)module;

/// 同步执行导入，需在后台队列调用；设置、键盘布局与剪贴板立即落盘，
/// 常用语与自造词写入共享用户数据目录，键盘下次弹出时加载。
/// 选中常用语或自造词且探到键盘占用用户词库时返回 YYIBackupErrorEngineBusy（「请先收起键盘再试」）。
/// 未开启完全访问时选中任一受限模块返回 YYIBackupErrorFullAccessRequired。
- (BOOL)importModules:(NSSet<NSNumber *> *)modules
                 mode:(YYIImportMode)mode
                error:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
