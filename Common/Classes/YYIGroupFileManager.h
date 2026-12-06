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

/// App 与键盘扩展共用的数据库路径
+ (NSURL *)commonDBURL;

/// App 与键盘扩展共享的 Rime 目录，只用来交换可写的小文件
+ (NSURL *)rimeUserDataPath;

/// 引擎真正使用的 user_data_dir：引擎只在键盘扩展里跑，可写状态留在扩展自己的沙盒，
/// 不依赖「允许完全访问」；App 侧没有引擎，落到共享容器等扩展来取
+ (NSURL *)imeUserDataPath;

/// 键盘扩展每次启动调用，留下"扩展确实起来过"的痕迹
+ (void)markKeyboardAlive;

/// 键盘扩展最近一次启动的时间，从未启动或容器不可用时返回 nil
+ (nullable NSDate *)keyboardAliveTime;

@end

NS_ASSUME_NONNULL_END
