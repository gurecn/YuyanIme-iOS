//
//  YYIPrivacyManager.m
//  Common
//

#import "YYIPrivacyManager.h"
#import "YYICommonHeader.h"
#import "YYIGroupFileManager.h"
#import "YYILocalStorageManager.h"

static NSString *const kPrivacyModeKey = @"YYIPrivacyMode";
static NSString *const kPrivacyCleanupTokenKey = @"YYIPrivacyCleanupToken";
static NSString *const kPrivacyAppliedTokenKey = @"YYIPrivacyCleanupAppliedToken";

@interface YYIPrivacyManager ()
+ (void)removeUserDbEntriesAtPath:(NSString *)path;
@end

@implementation YYIPrivacyManager

+ (NSUserDefaults *)groupDefaults {
    return [[NSUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];
}

+ (YYIPrivacyMode)mode {
    NSInteger raw = [[self groupDefaults] integerForKey:kPrivacyModeKey];
    if (raw < YYIPrivacyModeNormal || raw > YYIPrivacyModeIncognito) {
        return YYIPrivacyModeNormal;
    }
    return (YYIPrivacyMode)raw;
}

+ (BOOL)isPrivacyEnabled {
    return [self mode] != YYIPrivacyModeNormal;
}

+ (BOOL)isIncognito {
    return [self mode] == YYIPrivacyModeIncognito;
}

+ (NSString *)titleForMode:(YYIPrivacyMode)mode {
    switch (mode) {
        case YYIPrivacyModePrivacy:
            return @"隐私";
        case YYIPrivacyModeIncognito:
            return @"无痕";
        default:
            return @"正常";
    }
}

+ (NSString *)detailForMode:(YYIPrivacyMode)mode {
    switch (mode) {
        case YYIPrivacyModePrivacy:
            return @"停止自造词与词频并清除已有记录";
        case YYIPrivacyModeIncognito:
            return @"隐私模式+剪切板、常用语禁用并清除";
        default:
            return @"完整功能";
    }
}

+ (void)applyMode:(YYIPrivacyMode)mode {
    NSUserDefaults *defaults = [self groupDefaults];
    [defaults setInteger:mode forKey:kPrivacyModeKey];
    if (mode != YYIPrivacyModeNormal) {
        [defaults setDouble:[NSDate date].timeIntervalSince1970 forKey:kPrivacyCleanupTokenKey];
    }

    if (mode == YYIPrivacyModeIncognito) {
        [[YYILocalStorageManager share] clearPasteboardHistory];
    }
}

#pragma mark - 清理令牌

+ (double)pendingCleanupToken {
    return [[self groupDefaults] doubleForKey:kPrivacyCleanupTokenKey];
}

+ (double)appliedCleanupToken {
    return [[NSUserDefaults standardUserDefaults] doubleForKey:kPrivacyAppliedTokenKey];
}

+ (BOOL)hasPendingCleanup {
    return [self pendingCleanupToken] > [self appliedCleanupToken];
}

+ (void)markCleanupApplied:(double)token {
    [[NSUserDefaults standardUserDefaults] setDouble:token forKey:kPrivacyAppliedTokenKey];
}

#pragma mark - 键盘扩展专用

+ (void)removeUserDictionaryFiles {
    NSString *root = [YYIGroupFileManager imeUserDataPath].path;
    if (root.length > 0) {
        [self removeUserDbEntriesAtPath:root];
    }
    // 上收前留在扩展沙盒的旧副本同样要清，避免降级或残留把已清除的用户词带回来
    NSURL *legacyURL = [YYIGroupFileManager legacySandboxUserDataURL];
    if (legacyURL.path.length > 0 && ![legacyURL.path isEqualToString:root ?: @""]) {
        [self removeUserDbEntriesAtPath:legacyURL.path];
    }
}

+ (void)removeUserDbEntriesAtPath:(NSString *)path {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *children = [fm contentsOfDirectoryAtPath:path error:nil];
    for (NSString *name in children) {
        NSString *child = [path stringByAppendingPathComponent:name];
        BOOL isDirectory = NO;
        if (![fm fileExistsAtPath:child isDirectory:&isDirectory]) {
            continue;
        }
        if ([name containsString:@".userdb"]) {
            [fm removeItemAtPath:child error:nil];
        } else if (isDirectory) {
            [self removeUserDbEntriesAtPath:child];
        }
    }
}

@end
