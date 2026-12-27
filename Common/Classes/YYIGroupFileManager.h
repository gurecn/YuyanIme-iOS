//
//  YYIGroupFileManager.h
//  YYIKeyboard
//
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface YYIGroupFileManager : NSObject

/// App Group 容器根目录
+ (NSURL *)rootDirURL;

/// App 与键盘扩展共用的数据库路径（Library/Application Support/Rime/common/YYIDB.db）
+ (NSURL *)commonDBURL;

/// 把旧 Library/Caches/common/YYIDB.db 一次性复制到 commonDBURL；新库已存在或旧库不存在时为空操作
+ (void)migrateLegacyCommonDBIfNeeded;

/// App 与键盘扩展共享的 Rime 用户数据目录（Library/Application Support/Rime/UserData）
+ (NSURL *)rimeUserDataPath;

/// 旧版扩展沙盒里的用户数据目录（Documents/UserData）；仅键盘扩展内返回，宿主无权访问返回 nil
+ (nullable NSURL *)legacySandboxUserDataURL;

/// 引擎真正使用的 user_data_dir：有「允许完全访问」时落在共享容器，
/// 否则留在键盘扩展自己的沙盒（引擎必须仍有可写目录）；App 侧没有引擎，恒为共享容器
+ (NSURL *)imeUserDataPathWithFullAccess:(BOOL)fullAccess;

/// 同上，按 YYILocalStorageManager.hasFullAccess 取状态
+ (NSURL *)imeUserDataPath;

/// 键盘扩展每次启动调用，留下"扩展确实起来过"的痕迹
+ (void)markKeyboardAlive;

/// 键盘扩展最近一次启动的时间，从未启动或容器不可用时返回 nil
+ (nullable NSDate *)keyboardAliveTime;

/// 键盘扩展同步「允许完全访问」状态到共享容器：开启时留下标记文件，关闭时尽力删除。
/// 宿主据此判断备份导出/导入能否使用常用语、自造词、键盘布局与剪贴板模块
+ (void)markKeyboardFullAccess:(BOOL)fullAccess;

/// 共享容器里是否存在完全访问标记；无容器、无标记或已被删除时均返回 NO
+ (BOOL)isKeyboardFullAccessMarked;

@end

NS_ASSUME_NONNULL_END
