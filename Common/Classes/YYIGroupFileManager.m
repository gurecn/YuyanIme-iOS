//
//  YYIGroupFileManager.m
//  YYIKeyboard
//
//

#import "YYIGroupFileManager.h"
#import "YYICommonHeader.h"

static NSString *kDBName = @"YYIDB.db";

@interface YYIGroupFileManager ()
+ (NSURL *)cachesURL;
+ (NSURL *)keyboardAliveURL;
@end

@implementation YYIGroupFileManager

+ (NSURL *)rootDirURL {
    return [[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:YYI_GROUP_IDENTIFER];
}

+ (NSURL *)commonDBURL {
    return [[self cachesURL] URLByAppendingPathComponent:[NSString stringWithFormat:@"common/%@", kDBName]];
}

+ (NSURL *)rimeUserDataPath {
    return [[self cachesURL] URLByAppendingPathComponent:@"UserData"];
}

+ (NSURL *)imeUserDataPath {
    // 引擎只在键盘扩展里跑，可写状态放扩展自己的沙盒：
    // 不开「允许完全访问」也拿得到，词库则始终从 bundle 的 prebuilt 目录读
    if ([NSBundle.mainBundle.bundlePath hasSuffix:@".appex"]) {
        NSString *path = [[NSHomeDirectory() stringByAppendingPathComponent:@"Documents"] stringByAppendingPathComponent:@"UserData"];
        return [NSURL fileURLWithPath:path];
    }
    return [self rimeUserDataPath];
}

+ (NSURL *)cachesURL {
    NSURL *url = [[[self rootDirURL] URLByAppendingPathComponent:@"Library"] URLByAppendingPathComponent:@"Caches"];
    BOOL isDirectory;
    if (![[NSFileManager defaultManager] fileExistsAtPath:url.path isDirectory:&isDirectory]) {
        [[NSFileManager defaultManager] createDirectoryAtURL:url withIntermediateDirectories:YES attributes:nil error:nil];
    }
    return url;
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

@end
