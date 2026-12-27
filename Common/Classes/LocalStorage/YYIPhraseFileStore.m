//
//  YYIPhraseFileStore.m
//  Common
//

#import "YYIPhraseFileStore.h"
#import "YYIGroupFileManager.h"
#include <errno.h>
#include <stdio.h>

NSErrorDomain const YYIPhraseFileStoreErrorDomain = @"com.yuyan.pinyin.phrasefile";

static NSString *const kPhrasesFileName = @"yuyan_phrases.txt";
static NSString *const kPhrasesHeader = @"# yuyan phrases: codes<TAB>keep<TAB>updated_at<TAB>content";

static NSError *YYIPhraseFileMakeError(YYIPhraseFileStoreError code, NSString *description) {
    return [NSError errorWithDomain:YYIPhraseFileStoreErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey: description ?: @""}];
}

@implementation YYIPhraseFileEntry
@end

@implementation YYIPhraseFileStore

+ (nullable NSString *)defaultFilePath {
    NSURL *dir = [YYIGroupFileManager rimeUserDataPath];
    if (dir.path.length == 0) {
        return nil;
    }
    return [dir.path stringByAppendingPathComponent:kPhrasesFileName];
}

#pragma mark - 读写

+ (NSArray<YYIPhraseFileEntry *> *)entriesFromText:(NSString *)text {
    NSMutableArray<YYIPhraseFileEntry *> *items = [NSMutableArray array];
    if (![text isKindOfClass:[NSString class]] || text.length == 0) {
        return items;
    }
    for (NSString *rawLine in [text componentsSeparatedByString:@"\n"]) {
        NSString *line = [rawLine hasSuffix:@"\r"] ? [rawLine substringToIndex:rawLine.length - 1] : rawLine;
        if (line.length == 0 || [line hasPrefix:@"#"]) {
            continue;
        }
        NSArray<NSString *> *fields = [line componentsSeparatedByString:@"\t"];
        if (fields.count < 4) {
            continue;
        }
        NSMutableArray<NSString *> *codes = [NSMutableArray array];
        for (NSString *field in [fields[0] componentsSeparatedByString:@","]) {
            NSString *code = [self trim:field];
            if (code.length > 0 && ![codes containsObject:code]) {
                [codes addObject:code];
            }
        }
        NSString *content = [self unescape:fields[3]];
        if (codes.count == 0 || content.length == 0) {
            continue;
        }
        YYIPhraseFileEntry *entry = [YYIPhraseFileEntry new];
        entry.codes = codes;
        entry.content = content;
        entry.keep = [[self trim:fields[1]] isEqualToString:@"1"];
        entry.updatedAt = [[self trim:fields[2]] longLongValue];
        [items addObject:entry];
    }
    return items;
}

+ (NSString *)textFromEntries:(NSArray<YYIPhraseFileEntry *> *)entries {
    NSMutableString *text = [NSMutableString stringWithFormat:@"%@\n", kPhrasesHeader];
    for (YYIPhraseFileEntry *entry in entries) {
        [text appendFormat:@"%@\t%@\t%lld\t%@\n",
                           [entry.codes componentsJoinedByString:@","],
                           entry.keep ? @"1" : @"0",
                           entry.updatedAt,
                           [self escape:entry.content]];
    }
    return text;
}

+ (nullable NSArray<YYIPhraseFileEntry *> *)readEntriesAtPath:(NSString *)path
                                                        error:(NSError * _Nullable * _Nullable)error {
    if (path.length == 0) {
        if (error) {
            *error = YYIPhraseFileMakeError(YYIPhraseFileStoreErrorReadFailed, @"常用语文件路径为空");
        }
        return nil;
    }
    if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
        return @[];
    }
    NSError *readError = nil;
    NSString *text = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&readError];
    if (!text) {
        if (error) {
            *error = YYIPhraseFileMakeError(YYIPhraseFileStoreErrorReadFailed,
                                            [NSString stringWithFormat:@"读取常用语文件失败：%@",
                                                                       readError.localizedDescription ?: @"未知错误"]);
        }
        return nil;
    }
    return [self entriesFromText:text];
}

+ (BOOL)writeEntries:(NSArray<YYIPhraseFileEntry *> *)entries
              toPath:(NSString *)path
               error:(NSError * _Nullable * _Nullable)error {
    if (path.length == 0) {
        if (error) {
            *error = YYIPhraseFileMakeError(YYIPhraseFileStoreErrorWriteFailed, @"常用语文件路径为空");
        }
        return NO;
    }
    NSData *data = [[self textFromEntries:entries] dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) {
        if (error) {
            *error = YYIPhraseFileMakeError(YYIPhraseFileStoreErrorWriteFailed, @"常用语编码失败");
        }
        return NO;
    }
    NSString *parent = [path stringByDeletingLastPathComponent];
    if (parent.length > 0 &&
        ![[NSFileManager defaultManager] createDirectoryAtPath:parent
                                   withIntermediateDirectories:YES
                                                    attributes:nil
                                                         error:nil]) {
        if (error) {
            *error = YYIPhraseFileMakeError(YYIPhraseFileStoreErrorWriteFailed, @"创建常用语目录失败");
        }
        return NO;
    }
    NSString *tempPath = [path stringByAppendingString:@".tmp"];
    NSError *writeError = nil;
    if (![data writeToFile:tempPath options:NSDataWritingAtomic error:&writeError]) {
        if (error) {
            *error = YYIPhraseFileMakeError(YYIPhraseFileStoreErrorWriteFailed,
                                            [NSString stringWithFormat:@"写入常用语文件失败：%@",
                                                                       writeError.localizedDescription ?: @"未知错误"]);
        }
        return NO;
    }
    if (rename(tempPath.fileSystemRepresentation, path.fileSystemRepresentation) != 0) {
        // 与引擎一致：覆盖失败时先删目标再重试一次
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        if (rename(tempPath.fileSystemRepresentation, path.fileSystemRepresentation) != 0) {
            int code = errno;
            [[NSFileManager defaultManager] removeItemAtPath:tempPath error:nil];
            if (error) {
                *error = YYIPhraseFileMakeError(YYIPhraseFileStoreErrorWriteFailed,
                                                [NSString stringWithFormat:@"替换常用语文件失败（errno %d）", code]);
            }
            return NO;
        }
    }
    return YES;
}

#pragma mark - 导入

+ (NSArray<YYIPhraseFileEntry *> *)normalizedEntries:(NSArray<YYIPhraseFileEntry *> *)entries {
    NSMutableArray<YYIPhraseFileEntry *> *items = [NSMutableArray array];
    if (![entries isKindOfClass:[NSArray class]]) {
        return items;
    }
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    long long now = (long long)([[NSDate date] timeIntervalSince1970] * 1000.0);
    for (id rawEntry in entries) {
        if (![rawEntry isKindOfClass:[YYIPhraseFileEntry class]]) {
            continue;
        }
        YYIPhraseFileEntry *entry = rawEntry;
        NSString *content = [self trim:entry.content];
        if (content.length == 0 || [seen containsObject:content]) {
            continue;
        }
        if (![entry.codes isKindOfClass:[NSArray class]]) {
            continue;
        }
        NSMutableArray<NSString *> *codes = [NSMutableArray array];
        for (id rawCode in entry.codes) {
            if (![rawCode isKindOfClass:[NSString class]]) {
                continue;
            }
            NSString *code = [self trim:rawCode].lowercaseString;
            if (code.length > 0) {
                [codes addObject:code];
            }
        }
        if (codes.count == 0) {
            continue;
        }
        [seen addObject:content];
        YYIPhraseFileEntry *valid = [YYIPhraseFileEntry new];
        valid.content = content;
        valid.codes = codes;
        valid.keep = entry.keep;
        valid.updatedAt = entry.updatedAt > 0 ? entry.updatedAt : now;
        [items addObject:valid];
    }
    return items;
}

+ (NSInteger)applyEntries:(NSArray<YYIPhraseFileEntry *> *)entries
                   toPath:(NSString *)path
                overwrite:(BOOL)overwrite
                    error:(NSError * _Nullable * _Nullable)error {
    NSArray<YYIPhraseFileEntry *> *incoming = [self normalizedEntries:entries];
    if (incoming.count == 0) {
        return 0;
    }
    NSMutableArray<YYIPhraseFileEntry *> *merged = [NSMutableArray array];
    if (!overwrite) {
        NSError *readError = nil;
        NSArray<YYIPhraseFileEntry *> *existing = [self readEntriesAtPath:path error:&readError];
        if (!existing) {
            if (error) {
                *error = readError ?: YYIPhraseFileMakeError(YYIPhraseFileStoreErrorReadFailed, @"读取常用语文件失败");
            }
            return -1;
        }
        [merged addObjectsFromArray:existing];
    }
    NSMutableSet<NSString *> *known = [NSMutableSet set];
    for (YYIPhraseFileEntry *item in merged) {
        [known addObject:item.content];
    }
    NSInteger added = 0;
    for (YYIPhraseFileEntry *entry in incoming) {
        if ([known containsObject:entry.content]) {
            continue;
        }
        [known addObject:entry.content];
        [merged addObject:entry];
        added++;
    }
    if (![self writeEntries:merged toPath:path error:error]) {
        return -1;
    }
    return overwrite ? (NSInteger)merged.count : added;
}

#pragma mark - 小工具

+ (NSString *)trim:(NSString *)value {
    if (value == nil) {
        return @"";
    }
    return [value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

+ (NSString *)escape:(NSString *)value {
    NSMutableString *text = [NSMutableString stringWithCapacity:value.length];
    for (NSUInteger i = 0; i < value.length; i++) {
        unichar ch = [value characterAtIndex:i];
        switch (ch) {
            case '\\':
                [text appendString:@"\\\\"];
                break;
            case '\t':
                [text appendString:@"\\t"];
                break;
            case '\n':
                [text appendString:@"\\n"];
                break;
            case '\r':
                [text appendString:@"\\r"];
                break;
            default:
                [text appendFormat:@"%C", ch];
                break;
        }
    }
    return text;
}

+ (NSString *)unescape:(NSString *)value {
    NSMutableString *text = [NSMutableString stringWithCapacity:value.length];
    for (NSUInteger i = 0; i < value.length; i++) {
        unichar ch = [value characterAtIndex:i];
        if (ch != '\\' || i + 1 >= value.length) {
            [text appendFormat:@"%C", ch];
            continue;
        }
        unichar next = [value characterAtIndex:++i];
        switch (next) {
            case 't':
                [text appendString:@"\t"];
                break;
            case 'n':
                [text appendString:@"\n"];
                break;
            case 'r':
                [text appendString:@"\r"];
                break;
            case '\\':
                [text appendString:@"\\"];
                break;
            default:
                [text appendFormat:@"\\%C", next];
                break;
        }
    }
    return text;
}

@end
