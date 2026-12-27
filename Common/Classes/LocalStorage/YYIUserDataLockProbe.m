//
//  YYIUserDataLockProbe.m
//  Common
//

#import "YYIUserDataLockProbe.h"
#import "YYIGroupFileManager.h"
#import "YYIUserDataBackupManager.h"
#include <fcntl.h>
#include <string.h>
#include <unistd.h>

// 键盘扩展只在启动时写一次 keyboard_alive，拿不到周期性心跳；
// 用短新鲜窗口覆盖「刚拉起、还没建会话持锁」的过渡期
static const NSTimeInterval kKeyboardAliveFreshInterval = 15.0;

@implementation YYIUserDataLockProbe

+ (BOOL)isUserDictLocked {
    NSString *root = [YYIGroupFileManager rimeUserDataPath].path;
    if (root.length == 0) {
        return NO;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *names = [fm contentsOfDirectoryAtPath:root error:nil];
    for (NSString *name in names) {
        if ([name rangeOfString:@".userdb"].location == NSNotFound) {
            continue;
        }
        NSString *unitPath = [root stringByAppendingPathComponent:name];
        BOOL isDirectory = NO;
        if (![fm fileExistsAtPath:unitPath isDirectory:&isDirectory] || !isDirectory) {
            continue;
        }
        NSString *lockPath = [unitPath stringByAppendingPathComponent:@"LOCK"];
        int fd = open(lockPath.fileSystemRepresentation, O_RDONLY);
        if (fd < 0) {
            continue;
        }
        struct flock range;
        memset(&range, 0, sizeof(range));
        range.l_type = F_WRLCK;
        range.l_whence = SEEK_SET;
        range.l_start = 0;
        range.l_len = 0;
        BOOL locked = NO;
        if (fcntl(fd, F_GETLK, &range) == 0 && range.l_type != F_UNLCK) {
            locked = YES;
        }
        close(fd);
        if (locked) {
            return YES;
        }
    }
    return NO;
}

+ (BOOL)isKeyboardRecentlyAlive {
    NSDate *aliveTime = [YYIGroupFileManager keyboardAliveTime];
    if (!aliveTime) {
        return NO;
    }
    return [[NSDate date] timeIntervalSinceDate:aliveTime] < kKeyboardAliveFreshInterval;
}

+ (BOOL)isBusy {
    return [self isUserDictLocked] || [self isKeyboardRecentlyAlive];
}

+ (NSError *)busyError {
    return [NSError errorWithDomain:YYIBackupErrorDomain
                               code:YYIBackupErrorEngineBusy
                           userInfo:@{NSLocalizedDescriptionKey: @"请先收起键盘再试"}];
}

@end
