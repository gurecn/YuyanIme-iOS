//
//  YYIUserDataLockProbe.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 宿主侧引擎用户数据占用探测：探共享用户词库目录下各 *.userdb/LOCK 的 fcntl 锁，
/// 并参考 keyboard_alive 的 mtime。只编进主 App target，不依赖 YYIRime。
/// 宿主不做 pause / ack 握手：iOS 扩展隐藏时会销毁会话释放 LevelDB 锁，
/// 探到占用直接拒绝导入 / 导出并提示「请先收起键盘再试」。
@interface YYIUserDataLockProbe : NSObject

/// 任一 *.userdb/LOCK 被其它进程持有 POSIX 写锁时返回 YES
+ (BOOL)isUserDictLocked;

/// keyboard_alive 刚更新过（扩展可能正在启动、尚未持锁）时返回 YES
+ (BOOL)isKeyboardRecentlyAlive;

/// 锁被占用或键盘刚启动
+ (BOOL)isBusy;

/// 统一错误：localizedDescription 为「请先收起键盘再试」
+ (NSError *)busyError;

@end

NS_ASSUME_NONNULL_END
