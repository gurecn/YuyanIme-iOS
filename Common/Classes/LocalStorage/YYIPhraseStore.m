//
//  YYIPhraseStore.m
//  Common
//
//

#import "YYIPhraseStore.h"
#import "YYIRime.h"
#import "YYILocalStorageManager.h"

@implementation YYIPhrase
@end

@implementation YYIPhraseStore

#pragma mark - 解码

+ (NSArray<YYIPhrase *> *)phrasesFromText:(NSString *)text {
    NSMutableArray<YYIPhrase *> *items = [NSMutableArray array];
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        NSString *row = [line hasSuffix:@"\r"] ? [line substringToIndex:line.length - 1] : line;
        if (row.length == 0 || [row hasPrefix:@"#"]) {
            continue;
        }
        // 编码可能带逗号，字段只用制表符分
        NSArray<NSString *> *fields = [row componentsSeparatedByString:@"\t"];
        if (fields.count < 4) {
            continue;
        }
        NSMutableArray<NSString *> *codes = [NSMutableArray array];
        for (NSString *code in [fields[0] componentsSeparatedByString:@","]) {
            if (code.length > 0 && ![codes containsObject:code]) {
                [codes addObject:code];
            }
        }
        NSString *content = [self unescape:fields[3]];
        if (codes.count == 0 || content.length == 0) {
            continue;
        }
        YYIPhrase *entry = [self phraseWithText:content codes:codes];
        entry.keep = [[self trim:fields[1]] isEqualToString:@"1"];
        entry.updatedAt = [[self trim:fields[2]] longLongValue];
        [items addObject:entry];
    }
    return [self sortedPhrases:items];
}

#pragma mark - 存储

+ (NSArray<YYIPhrase *> *)allPhrases {
    // 未授权不展示常用语；读通道与写通道同步关闭
    if (![YYILocalStorageManager share].hasFullAccess) {
        return @[];
    }
    return [self phrasesFromText:[YYIRime phraseText]];
}

+ (BOOL)addContent:(NSString *)content codes:(NSString *)codes {
    if (![YYILocalStorageManager share].hasFullAccess) {
        return NO;
    }
    NSString *trimmedContent = [self trim:content];
    NSString *trimmedCodes = [self trim:codes];
    if (trimmedContent.length == 0 || trimmedCodes.length == 0) {
        return NO;
    }
    return [YYIRime addPhraseWithCodes:trimmedCodes content:trimmedContent];
}

+ (NSString *)defaultCodeForContent:(NSString *)content {
    NSString *trimmed = [self trim:content];
    if (trimmed.length == 0) {
        return @"";
    }
    return [YYIRime phraseCodeForContent:trimmed];
}

+ (BOOL)removeContent:(NSString *)content {
    if (![YYILocalStorageManager share].hasFullAccess) {
        return NO;
    }
    if ([self trim:content].length == 0) {
        return NO;
    }
    return [YYIRime removePhraseWithContent:content];
}

+ (BOOL)clearAll {
    return [YYIRime clearPhrases];
}

#pragma mark - 小工具

+ (YYIPhrase *)phraseWithText:(NSString *)content codes:(NSArray<NSString *> *)codes {
    YYIPhrase *entry = [YYIPhrase new];
    entry.content = content;
    entry.codes = codes;
    entry.keep = NO;
    entry.updatedAt = [self now];
    return entry;
}

+ (long long)now {
    return (long long)([[NSDate date] timeIntervalSince1970] * 1000);
}

+ (NSArray<YYIPhrase *> *)sortedPhrases:(NSArray<YYIPhrase *> *)items {
    return [items sortedArrayUsingComparator:^NSComparisonResult(YYIPhrase *a, YYIPhrase *b) {
        if (a.keep != b.keep) {
            return a.keep ? NSOrderedAscending : NSOrderedDescending;
        }
        if (a.updatedAt == b.updatedAt) {
            return NSOrderedSame;
        }
        return a.updatedAt > b.updatedAt ? NSOrderedAscending : NSOrderedDescending;
    }];
}

+ (NSString *)trim:(NSString *)value {
    if (value == nil) {
        return @"";
    }
    return [value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

// 引擎会把一条拼音补齐成九键、双拼写法，展示时挑回用户能看懂的那套全拼：
// 优先带非九键字母的编码，因为九键写法只用得着 adgjmptw 这八个字母
+ (NSString *)displayCodeForCodes:(NSArray<NSString *> *)codes {
    NSMutableArray<NSString *> *letters = [NSMutableArray array];
    for (NSString *code in codes) {
        if ([self isLetters:code]) {
            [letters addObject:code];
        }
    }
    for (NSString *code in letters) {
        if ([code rangeOfString:@"[^adgjmptw]" options:NSRegularExpressionSearch].location != NSNotFound) {
            return code;
        }
    }
    return letters.firstObject ?: @"";
}

+ (BOOL)isLetters:(NSString *)code {
    if (code.length == 0) {
        return NO;
    }
    for (NSUInteger i = 0; i < code.length; i++) {
        unichar ch = [code characterAtIndex:i];
        if (ch < 'a' || ch > 'z') {
            return NO;
        }
    }
    return YES;
}

+ (NSString *)unescape:(NSString *)value {
    NSMutableString *text = [NSMutableString string];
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
