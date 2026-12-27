//
//  YYIUserDataMigration.m
//  Common
//

#import "YYIUserDataMigration.h"
#import "YYIGroupFileManager.h"

static NSString *const kUserDataMigrationMarker = @".legacy_userdata_migrated";
static NSString *const kUserDataMigrationStaging = @"UserData.migrating";
static NSString *const kPhrasesFileName = @"yuyan_phrases.txt";

@implementation YYIUserDataMigration

+ (void)migrateIfNeededWithFullAccess:(BOOL)fullAccess {
    if (!fullAccess) {
        return;
    }
    NSURL *legacyURL = [YYIGroupFileManager legacySandboxUserDataURL];
    NSURL *destURL = [YYIGroupFileManager rimeUserDataPath];
    if (legacyURL.path.length == 0 || destURL.path.length == 0) {
        return;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *baseURL = [destURL URLByDeletingLastPathComponent];
    NSURL *markerURL = [baseURL URLByAppendingPathComponent:kUserDataMigrationMarker];
    if ([fm fileExistsAtPath:markerURL.path] || ![fm fileExistsAtPath:legacyURL.path]) {
        return;
    }
    if (![fm createDirectoryAtURL:baseURL withIntermediateDirectories:YES attributes:nil error:nil]) {
        return;
    }
    NSURL *stagingURL = [baseURL URLByAppendingPathComponent:kUserDataMigrationStaging];
    [fm removeItemAtURL:stagingURL error:nil];
    if (![fm copyItemAtURL:legacyURL toURL:stagingURL error:nil]) {
        [fm removeItemAtURL:stagingURL error:nil];
        return;
    }
    if (![fm createDirectoryAtURL:destURL withIntermediateDirectories:YES attributes:nil error:nil]) {
        [fm removeItemAtURL:stagingURL error:nil];
        return;
    }
    // 目标目录可能已有引擎补出的 user.yaml / installation.yaml：只补充缺失条目，不覆盖目标已有文件
    NSArray<NSString *> *names = [fm contentsOfDirectoryAtPath:stagingURL.path error:nil];
    for (NSString *name in names) {
        NSURL *source = [stagingURL URLByAppendingPathComponent:name];
        NSURL *target = [destURL URLByAppendingPathComponent:name];
        if ([fm fileExistsAtPath:target.path]) {
            continue;
        }
        if (![fm moveItemAtURL:source toURL:target error:nil]) {
            // 未写标记前失败，下次启动重来；已落位的条目会被跳过
            [fm removeItemAtURL:stagingURL error:nil];
            return;
        }
    }
    [fm removeItemAtURL:stagingURL error:nil];
    [fm createFileAtPath:markerURL.path contents:[NSData data] attributes:nil];
}

+ (void)removeLegacyPhrasesFile {
    NSURL *legacyURL = [YYIGroupFileManager legacySandboxUserDataURL];
    if (legacyURL.path.length == 0) {
        return;
    }
    NSString *path = [legacyURL.path stringByAppendingPathComponent:kPhrasesFileName];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
}

@end
