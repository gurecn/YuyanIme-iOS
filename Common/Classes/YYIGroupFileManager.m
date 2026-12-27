//
//  YYIGroupFileManager.m
//  YYIKeyboard
//
//

#import "YYIGroupFileManager.h"
#import "YYICommonHeader.h"
#import "YYILocalStorageManager.h"

static NSString *kDBName = @"YYIDB.db";

@interface YYIGroupFileManager ()
+ (NSURL *)rimeBaseURL;
+ (NSURL *)legacyCommonDBURL;
+ (NSURL *)keyboardAliveURL;
+ (NSURL *)keyboardFullAccessURL;
@end

@implementation YYIGroupFileManager

+ (NSURL *)rootDirURL {
    return [[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:YYI_GROUP_IDENTIFER];
}

+ (NSURL *)rimeBaseURL {
    return [[[[self rootDirURL] URLByAppendingPathComponent:@"Library"] URLByAppendingPathComponent:@"Application Support"] URLByAppendingPathComponent:@"Rime"];
}

+ (NSURL *)keyboardFullAccessURL {
    return [[self rootDirURL] URLByAppendingPathComponent:@"keyboard_full_access"];
}

+ (NSURL *)legacyCommonDBURL {
    NSURL *caches = [[[self rootDirURL] URLByAppendingPathComponent:@"Library"] URLByAppendingPathComponent:@"Caches"];
    return [[caches URLByAppendingPathComponent:@"common"] URLByAppendingPathComponent:kDBName];
}

+ (NSURL *)commonDBURL {
    return [[[self rimeBaseURL] URLByAppendingPathComponent:@"common"] URLByAppendingPathComponent:kDBName];
}

+ (void)migrateLegacyCommonDBIfNeeded {
    NSURL *newURL = [self commonDBURL];
    NSURL *oldURL = [self legacyCommonDBURL];
    if (newURL.path.length == 0 || oldURL.path.length == 0) {
        return;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    if ([fm fileExistsAtPath:newURL.path] || ![fm fileExistsAtPath:oldURL.path]) {
        return;
    }
    [fm createDirectoryAtURL:[newURL URLByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:nil error:nil];
    // 宿主与扩展可能并发迁移：失败时多半是对方已完成复制
    [fm copyItemAtURL:oldURL toURL:newURL error:nil];
}

+ (NSURL *)rimeUserDataPath {
    return [[self rimeBaseURL] URLByAppendingPathComponent:@"UserData"];
}

+ (nullable NSURL *)legacySandboxUserDataURL {
    if (![[[NSBundle mainBundle] bundlePath] hasSuffix:@".appex"]) {
        return nil;
    }
    NSString *path = [[NSHomeDirectory() stringByAppendingPathComponent:@"Documents"] stringByAppendingPathComponent:@"UserData"];
    return [NSURL fileURLWithPath:path];
}

+ (NSURL *)imeUserDataPathWithFullAccess:(BOOL)fullAccess {
    if (!fullAccess) {
        NSURL *sandboxURL = [self legacySandboxUserDataURL];
        if (sandboxURL) {
            return sandboxURL;
        }
    }
    return [self rimeUserDataPath];
}

+ (NSURL *)imeUserDataPath {
    return [self imeUserDataPathWithFullAccess:[YYILocalStorageManager share].hasFullAccess];
}

+ (NSURL *)keyboardAliveURL {
    return [[self rootDirURL] URLByAppendingPathComponent:@"keyboard_alive"];
}

+ (void)markKeyboardAlive {
    NSURL *url = [self keyboardAliveURL];
    if (!url) {
        return;
    }
    // 落在容器根目录：不必先建子目录。共享容器要「允许完全访问」才写得进来，
    // 所以这里只是尽力留痕，写失败时引导页还有别的判据兜底
    [[NSFileManager defaultManager] createFileAtPath:url.path contents:[NSData data] attributes:nil];
}

+ (NSDate *)keyboardAliveTime {
    NSURL *url = [self keyboardAliveURL];
    if (!url) {
        return nil;
    }
    return [[NSFileManager defaultManager] attributesOfItemAtPath:url.path error:nil][NSFileModificationDate];
}

+ (void)markKeyboardFullAccess:(BOOL)fullAccess {
    NSURL *url = [self keyboardFullAccessURL];
    if (!url) {
        return;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    if (fullAccess) {
        [fm createFileAtPath:url.path contents:[NSData data] attributes:nil];
    } else {
        // 关闭完全访问后容器多半已不可写，这里尽力删除；删不掉时宿主可能仍读到旧标记
        [fm removeItemAtURL:url error:nil];
    }
}

+ (BOOL)isKeyboardFullAccessMarked {
    NSURL *url = [self keyboardFullAccessURL];
    if (!url) {
        return NO;
    }
    return [[NSFileManager defaultManager] fileExistsAtPath:url.path];
}

@end
