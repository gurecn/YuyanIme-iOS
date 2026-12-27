//
//  YYIUserDataMigration.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 把旧版留在键盘扩展沙盒 Documents/UserData 的用户数据一次性搬进 App Group 的 Rime/UserData：
/// 纯文件复制，不依赖 librime，只在键盘扩展内、且开启「允许完全访问」时执行。
/// 旧目录保留以便降级；复制成功后才写完成标记，失败 / 中断下次启动可重入重试。
@interface YYIUserDataMigration : NSObject

/// 引擎启动前调用：先复制到暂存目录，再按条目落到目标目录；无旧数据或已完成时为空操作
+ (void)migrateIfNeededWithFullAccess:(BOOL)fullAccess;

/// 无痕清理时删除旧沙盒目录下的常用语文件（旧目录保留作降级用，但不应残留已清除内容）
+ (void)removeLegacyPhrasesFile;

@end

NS_ASSUME_NONNULL_END
