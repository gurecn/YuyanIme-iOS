//
//  YYIUserDataBackupManager.m
//  Common
//

#import "YYIUserDataBackupManager.h"
#import "YYICommonHeader.h"
#import "YYIGroupFileManager.h"
#import "YYILocalStorageManager.h"
#import "YYIKBSettingModel.h"
#import "YYIPasteboardStorageModel.h"
#import "YYIDataBase.h"
#import "YYIPhraseFileStore.h"
#import "YYIUserDataLockProbe.h"
#import "YYIKeyboardLocalStorage.h"
#import <CoreFoundation/CoreFoundation.h>
#include <math.h>
#include <zlib.h>

NSErrorDomain const YYIBackupErrorDomain = @"com.yuyan.pinyin.backup";

static const uint64_t kMaxZipEntryUncompressedSize = 512ULL * 1024 * 1024;

// 键盘几何合法范围：与 YYIInputView 的夹取范围、HarmonyOS 备份校验一致
static const double kBackupMinKeyboardHeight = 150.0;
static const double kBackupMaxKeyboardHeight = 320.0;
static const double kBackupMinKeyboardWidthRatio = 0.65;
static const double kBackupMinOneHandedWidthRatio = 0.5;
static const double kBackupMaxWidthRatio = 1.0;
static const double kBackupMinOffsetRatio = -1.0;
static const double kBackupMaxOffsetRatio = 1.0;

static NSError *YYIBackupMakeError(YYIBackupError code, NSString *description) {
    return [NSError errorWithDomain:YYIBackupErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey: description ?: @""}];
}

static BOOL YYIUserDictIsSafeSegment(NSString *name) {
    if (name.length == 0 || [name containsString:@"/"] || [name isEqualToString:@"."] || [name isEqualToString:@".."]) {
        return NO;
    }
    for (NSUInteger i = 0; i < name.length; i++) {
        unichar ch = [name characterAtIndex:i];
        BOOL isAlpha = (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z');
        BOOL isDigit = ch >= '0' && ch <= '9';
        if (!isAlpha && !isDigit && ch != '.' && ch != '_' && ch != '-') {
            return NO;
        }
    }
    return YES;
}

static BOOL YYIJSONNumberValue(id value, double *outValue) {
    if (![value isKindOfClass:[NSNumber class]]) {
        return NO;
    }
    if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) {
        return NO;
    }
    double number = [(NSNumber *)value doubleValue];
    if (!isfinite(number)) {
        return NO;
    }
    if (outValue) {
        *outValue = number;
    }
    return YES;
}

static BOOL YYIJSONBoolValue(id value, BOOL *outValue) {
    if (![value isKindOfClass:[NSNumber class]]) {
        return NO;
    }
    if (CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID()) {
        return NO;
    }
    if (outValue) {
        *outValue = [(NSNumber *)value boolValue];
    }
    return YES;
}

static BOOL YYIJSONIntegerValue(id value, NSInteger minValue, NSInteger maxValue, NSInteger *outValue) {
    double number = 0;
    if (!YYIJSONNumberValue(value, &number)) {
        return NO;
    }
    double rounded = round(number);
    if (fabs(number - rounded) >= 0.001 || rounded < (double)minValue || rounded > (double)maxValue) {
        return NO;
    }
    if (outValue) {
        *outValue = (NSInteger)rounded;
    }
    return YES;
}

#pragma mark - ZIP 写入（仅 Store，不压缩）

static void YYIAppendUInt16(NSMutableData *data, uint16_t value) {
    uint8_t bytes[2] = {(uint8_t)(value & 0xFF), (uint8_t)((value >> 8) & 0xFF)};
    [data appendBytes:bytes length:sizeof(bytes)];
}

static void YYIAppendUInt32(NSMutableData *data, uint32_t value) {
    uint8_t bytes[4] = {
        (uint8_t)(value & 0xFF),
        (uint8_t)((value >> 8) & 0xFF),
        (uint8_t)((value >> 16) & 0xFF),
        (uint8_t)((value >> 24) & 0xFF),
    };
    [data appendBytes:bytes length:sizeof(bytes)];
}

static uint32_t YYICRC32(NSData *data) {
    static uint32_t table[256];
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        for (uint32_t i = 0; i < 256; i++) {
            uint32_t c = i;
            for (int j = 0; j < 8; j++) {
                c = (c & 1) ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
            }
            table[i] = c;
        }
    });
    const uint8_t *bytes = (const uint8_t *)data.bytes;
    NSUInteger length = data.length;
    uint32_t crc = 0xFFFFFFFFu;
    for (NSUInteger i = 0; i < length; i++) {
        crc = table[(crc ^ bytes[i]) & 0xFF] ^ (crc >> 8);
    }
    return crc ^ 0xFFFFFFFFu;
}

static void YYIDOSTimeDate(NSDate *date, uint16_t *outTime, uint16_t *outDate) {
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    NSDateComponents *components = [calendar components:NSCalendarUnitYear |
                                                    NSCalendarUnitMonth |
                                                    NSCalendarUnitDay |
                                                    NSCalendarUnitHour |
                                                    NSCalendarUnitMinute |
                                                    NSCalendarUnitSecond
                                               fromDate:date ?: [NSDate date]];
    NSInteger year = MAX((NSInteger)1980, components.year);
    if (outTime) {
        *outTime = (uint16_t)((components.hour << 11) | (components.minute << 5) | (components.second / 2));
    }
    if (outDate) {
        *outDate = (uint16_t)(((year - 1980) << 9) | (components.month << 5) | components.day);
    }
}

@interface YYIBackupZipWriter : NSObject
- (nullable instancetype)initWithURL:(NSURL *)url;
- (BOOL)addData:(NSData *)data name:(NSString *)name error:(NSError * _Nullable * _Nullable)error;
- (BOOL)finish:(NSError * _Nullable * _Nullable)error;
@end

@implementation YYIBackupZipWriter {
    NSFileHandle *_handle;
    NSMutableArray<NSDictionary *> *_entries;
    uint64_t _offset;
    NSDate *_timestamp;
    BOOL _closed;
}

- (nullable instancetype)initWithURL:(NSURL *)url {
    self = [super init];
    if (self) {
        NSFileManager *fm = [NSFileManager defaultManager];
        [fm createDirectoryAtURL:url.URLByDeletingLastPathComponent
     withIntermediateDirectories:YES
                      attributes:nil
                           error:nil];
        [fm removeItemAtURL:url error:nil];
        if (![fm createFileAtPath:url.path contents:nil attributes:nil]) {
            return nil;
        }
        NSError *error = nil;
        _handle = [NSFileHandle fileHandleForWritingToURL:url error:&error];
        if (!_handle) {
            return nil;
        }
        _entries = [NSMutableArray array];
        _timestamp = [NSDate date];
        _offset = 0;
    }
    return self;
}

- (BOOL)writeData:(NSData *)data error:(NSError * _Nullable * _Nullable)error {
    NSError *writeError = nil;
    if (![_handle writeData:data error:&writeError]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed,
                                        [NSString stringWithFormat:@"写入备份文件失败：%@", writeError.localizedDescription ?: @"未知错误"]);
        }
        return NO;
    }
    _offset += data.length;
    return YES;
}

- (BOOL)addData:(NSData *)data name:(NSString *)name error:(NSError * _Nullable * _Nullable)error {
    if (_closed) {
        return NO;
    }
    NSData *nameData = [name dataUsingEncoding:NSUTF8StringEncoding];
    if (nameData.length == 0 || nameData.length > 0xFFFF || data.length > 0xFFFFFFFFu) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"备份条目过大或文件名无效");
        }
        return NO;
    }

    uint32_t crc = YYICRC32(data);
    uint32_t size = (uint32_t)data.length;
    uint16_t dosTime = 0;
    uint16_t dosDate = 0;
    YYIDOSTimeDate(_timestamp, &dosTime, &dosDate);
    uint64_t localOffset = _offset;

    NSMutableData *header = [NSMutableData data];
    YYIAppendUInt32(header, 0x04034b50u);
    YYIAppendUInt16(header, 20);
    YYIAppendUInt16(header, 0x0800);
    YYIAppendUInt16(header, 0);
    YYIAppendUInt16(header, dosTime);
    YYIAppendUInt16(header, dosDate);
    YYIAppendUInt32(header, crc);
    YYIAppendUInt32(header, size);
    YYIAppendUInt32(header, size);
    YYIAppendUInt16(header, (uint16_t)nameData.length);
    YYIAppendUInt16(header, 0);
    [header appendData:nameData];

    if (![self writeData:header error:error] || ![self writeData:data error:error]) {
        return NO;
    }

    [_entries addObject:@{
        @"name": nameData,
        @"crc": @(crc),
        @"size": @(size),
        @"offset": @(localOffset),
        @"time": @(dosTime),
        @"date": @(dosDate),
    }];
    return YES;
}

- (BOOL)finish:(NSError * _Nullable * _Nullable)error {
    if (_closed) {
        return NO;
    }
    if (_entries.count > 0xFFFF) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"备份文件数量过多");
        }
        return NO;
    }

    NSMutableData *central = [NSMutableData data];
    for (NSDictionary *entry in _entries) {
        NSData *nameData = entry[@"name"];
        YYIAppendUInt32(central, 0x02014b50u);
        YYIAppendUInt16(central, 20);
        YYIAppendUInt16(central, 20);
        YYIAppendUInt16(central, 0x0800);
        YYIAppendUInt16(central, 0);
        YYIAppendUInt16(central, (uint16_t)[entry[@"time"] unsignedShortValue]);
        YYIAppendUInt16(central, (uint16_t)[entry[@"date"] unsignedShortValue]);
        YYIAppendUInt32(central, [entry[@"crc"] unsignedIntValue]);
        YYIAppendUInt32(central, [entry[@"size"] unsignedIntValue]);
        YYIAppendUInt32(central, [entry[@"size"] unsignedIntValue]);
        YYIAppendUInt16(central, (uint16_t)nameData.length);
        YYIAppendUInt16(central, 0);
        YYIAppendUInt16(central, 0);
        YYIAppendUInt16(central, 0);
        YYIAppendUInt16(central, 0);
        YYIAppendUInt32(central, 0);
        YYIAppendUInt32(central, (uint32_t)[entry[@"offset"] unsignedLongLongValue]);
        [central appendData:nameData];
    }

    uint64_t centralOffset = _offset;
    if (![self writeData:central error:error]) {
        return NO;
    }

    NSMutableData *tail = [NSMutableData data];
    YYIAppendUInt32(tail, 0x06054b50u);
    YYIAppendUInt16(tail, 0);
    YYIAppendUInt16(tail, 0);
    YYIAppendUInt16(tail, (uint16_t)_entries.count);
    YYIAppendUInt16(tail, (uint16_t)_entries.count);
    YYIAppendUInt32(tail, (uint32_t)central.length);
    YYIAppendUInt32(tail, (uint32_t)centralOffset);
    YYIAppendUInt16(tail, 0);
    if (![self writeData:tail error:error]) {
        return NO;
    }

    _closed = YES;
    NSError *closeError = nil;
    if (![_handle closeAndReturnError:&closeError]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed,
                                        [NSString stringWithFormat:@"关闭备份文件失败：%@", closeError.localizedDescription ?: @"未知错误"]);
        }
        return NO;
    }
    return YES;
}

- (void)dealloc {
    if (!_closed) {
        [_handle closeAndReturnError:nil];
    }
}

@end

#pragma mark - 导出管理

@interface YYIUserDataBackupManager ()
+ (NSArray<NSDictionary *> *)phrasesPayloadWithError:(NSError * _Nullable * _Nullable)error;
+ (NSDictionary<NSString *, id> *)keyboardLayoutPayload;
+ (NSArray<NSString *> *)userDictUnitNamesAtRoot:(NSString *)root;
+ (BOOL)addUserDictToWriter:(YYIBackupZipWriter *)writer error:(NSError * _Nullable * _Nullable)error;
+ (BOOL)addDirectoryContentsAtPath:(NSString *)directory
                         zipPrefix:(NSString *)zipPrefix
                            writer:(YYIBackupZipWriter *)writer
                             error:(NSError * _Nullable * _Nullable)error;
+ (BOOL)validateFullAccessForModules:(NSSet<NSNumber *> *)modules error:(NSError * _Nullable * _Nullable)error;
@end

@implementation YYIUserDataBackupManager

+ (NSArray<NSNumber *> *)allModules {
    return @[
        @(YYIBackupModuleSettings),
        @(YYIBackupModulePhrases),
        @(YYIBackupModuleUserDict),
        @(YYIBackupModuleKeyboardLayout),
        @(YYIBackupModuleClipboard),
    ];
}

+ (NSArray<NSNumber *> *)defaultExportModules {
    return @[
        @(YYIBackupModuleSettings),
        @(YYIBackupModulePhrases),
        @(YYIBackupModuleUserDict),
        @(YYIBackupModuleKeyboardLayout),
    ];
}

+ (NSArray<NSNumber *> *)defaultImportModules {
    return @[
        @(YYIBackupModuleSettings),
        @(YYIBackupModulePhrases),
        @(YYIBackupModuleUserDict),
        @(YYIBackupModuleKeyboardLayout),
    ];
}

+ (NSString *)identifierForModule:(YYIBackupModule)module {
    switch (module) {
        case YYIBackupModuleSettings:
            return @"settings";
        case YYIBackupModulePhrases:
            return @"phrases";
        case YYIBackupModuleUserDict:
            return @"user_dict";
        case YYIBackupModuleKeyboardLayout:
            return @"keyboard_layout";
        case YYIBackupModuleClipboard:
            return @"clipboard";
    }
    return @"";
}

+ (NSString *)titleForModule:(YYIBackupModule)module {
    switch (module) {
        case YYIBackupModuleSettings:
            return @"设置";
        case YYIBackupModulePhrases:
            return @"常用语";
        case YYIBackupModuleUserDict:
            return @"自造词";
        case YYIBackupModuleKeyboardLayout:
            return @"键盘布局与大小";
        case YYIBackupModuleClipboard:
            return @"剪贴板历史";
    }
    return @"";
}

+ (NSString *)detailForModule:(YYIBackupModule)module {
    switch (module) {
        case YYIBackupModuleSettings:
            return @"输入设置、按键音效与候选词字号";
        case YYIBackupModulePhrases:
            return @"自定义短语与快捷编码";
        case YYIBackupModuleUserDict:
            return @"输入学习得到的词与词频";
        case YYIBackupModuleKeyboardLayout:
            return @"键盘类型、高度、宽度与位置";
        case YYIBackupModuleClipboard:
            return @"剪贴板历史（最多 150 条）";
    }
    return @"";
}

+ (NSArray<NSNumber *> *)fullAccessRequiredModules {
    return @[
        @(YYIBackupModulePhrases),
        @(YYIBackupModuleUserDict),
        @(YYIBackupModuleKeyboardLayout),
        @(YYIBackupModuleClipboard),
    ];
}

+ (BOOL)requiresFullAccessForModule:(YYIBackupModule)module {
    return [[self fullAccessRequiredModules] containsObject:@(module)];
}

+ (BOOL)hasBackupFullAccess {
    return [YYIGroupFileManager isKeyboardFullAccessMarked];
}

+ (NSString *)fullAccessRequiredReason {
    return @"需在系统设置中开启语燕的「允许完全访问」并打开一次键盘";
}

+ (BOOL)validateFullAccessForModules:(NSSet<NSNumber *> *)modules error:(NSError * _Nullable * _Nullable)error {
    if ([self hasBackupFullAccess]) {
        return YES;
    }
    for (NSNumber *number in [self fullAccessRequiredModules]) {
        if (![modules containsObject:number]) {
            continue;
        }
        YYIBackupModule module = (YYIBackupModule)number.integerValue;
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorFullAccessRequired,
                                        [NSString stringWithFormat:@"使用「%@」%@，当前仅「设置」模块可用",
                                         [self titleForModule:module],
                                         [self fullAccessRequiredReason]]);
        }
        return NO;
    }
    return YES;
}

#pragma mark - 导出

+ (NSString *)exportFileNameForDate:(NSDate *)date {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.dateFormat = @"yyyy-MM-dd_HH-mm-ss";
    return [NSString stringWithFormat:@"yuyanIme_%@.zip", [formatter stringFromDate:date ?: [NSDate date]]];
}

+ (nullable NSData *)jsonDataForObject:(id)object error:(NSError * _Nullable * _Nullable)error {
    if (![NSJSONSerialization isValidJSONObject:object]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"备份数据序列化失败");
        }
        return nil;
    }
    NSError *jsonError = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:object options:0 error:&jsonError];
    if (!data && error) {
        *error = YYIBackupMakeError(YYIBackupErrorWriteFailed,
                                    [NSString stringWithFormat:@"备份数据序列化失败：%@", jsonError.localizedDescription ?: @"未知错误"]);
    }
    return data;
}

+ (NSDictionary *)settingsPayload {
    YYILocalStorageManager *storage = [YYILocalStorageManager share];
    YYIKBSettingModel *setting = [storage inputSetting];
    NSString *schema = setting.doublePinyinSchema.length > 0 ? setting.doublePinyinSchema : @"flypy";
    NSString *candidateSize = [NSString stringWithFormat:@"%.0f", storage.candidateFontSize];
    return @{
        YYISettingKeyChineseJianFanEnable: @{@"type": @"boolean", @"value": @(setting.jianFanChange)},
        YYISettingKeyChineseExtendedCharsetEnable: @{@"type": @"boolean", @"value": @(setting.extendedCharset)},
        YYISettingKeyChineseAssociationEnable: @{@"type": @"boolean", @"value": @(setting.chineseThink)},
        YYISettingKeyChineseAssociationDateEnable: @{@"type": @"boolean", @"value": @(setting.datePredict)},
        YYISettingKeySpaceThinkEnable: @{@"type": @"boolean", @"value": @(setting.spaceThink)},
        YYISettingKeyCnEnInputEnable: @{@"type": @"boolean", @"value": @(setting.cnEnInput)},
        YYISettingKeySearchEnglishCellEnable: @{@"type": @"boolean", @"value": @(setting.searchEnglishCell)},
        YYISettingKeyAbcSpaceAutoEnable: @{@"type": @"boolean", @"value": @(setting.abcSpaceAuto)},
        YYISettingKeyEmojiInputEnable: @{@"type": @"boolean", @"value": @(setting.showEmoji)},
        YYISettingKeyDoublePinyinSchemaMode: @{@"type": @"string", @"value": schema},
        YYISettingKeyKeyboardMnemonicShowEnable: @{@"type": @"boolean", @"value": @(setting.doublePinyinMnemonic)},
        YYISettingKeySpaceSwipeMoveCursor: @{@"type": @"boolean", @"value": @(setting.spaceSwipeMoveCursor)},
        YYISettingKeySwipeMoveCursorSpeed: @{@"type": @"int", @"value": @(setting.spaceSwipeMoveCursorSpeed)},
        YYISettingKeyKeyboardBalloonShowEnable: @{@"type": @"boolean", @"value": @(setting.keyboardBalloonShow)},
        YYISettingKeyLongPressTimeout: @{@"type": @"int", @"value": @(setting.longPressTimeout)},
        YYISettingKeyLx17WithLeftPrefixEnable: @{@"type": @"boolean", @"value": @(setting.lx17WithLeftPrefix)},
        YYISettingKeyCandidateSize: @{@"type": @"string", @"value": candidateSize},
        YYISettingKeyKeyPressSoundEnable: @{@"type": @"boolean", @"value": @(storage.keyPressSoundEnable)},
        YYISettingKeyKeyPressSoundLevel: @{@"type": @"int", @"value": @(storage.keyPressSoundLevel)},
        YYISettingKeyKeyPressVibrationEnable: @{@"type": @"boolean", @"value": @(storage.keyPressVibrationEnable)},
        YYISettingKeyKeyPressVibrationLevel: @{@"type": @"int", @"value": @(storage.keyPressVibrationLevel)},
    };
}

+ (NSDictionary *)clipboardPayload {
    NSArray<YYIPasteboardStorageModel *> *history = [[YYILocalStorageManager share] queryPasteboardHistory];
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray arrayWithCapacity:history.count];
    for (YYIPasteboardStorageModel *model in history) {
        if (model.content.length == 0) {
            continue;
        }
        long long time = (long long)(model.modifiedTime.timeIntervalSince1970 * 1000.0);
        [entries addObject:@{
            @"content": model.content,
            @"isKeep": @0,
            @"time": @(time),
        }];
    }
    return @{@"entries": entries};
}

+ (NSArray<NSDictionary *> *)phrasesPayloadWithError:(NSError * _Nullable * _Nullable)error {
    NSString *path = [YYIPhraseFileStore defaultFilePath];
    if (path.length == 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorReadFailed, @"无法访问共享用户数据目录");
        }
        return nil;
    }
    NSError *readError = nil;
    NSArray<YYIPhraseFileEntry *> *entries = [YYIPhraseFileStore readEntriesAtPath:path error:&readError];
    if (!entries) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorReadFailed,
                                        readError.localizedDescription ?: @"读取常用语失败");
        }
        return nil;
    }
    NSMutableArray<NSDictionary *> *result = [NSMutableArray arrayWithCapacity:entries.count];
    for (YYIPhraseFileEntry *entry in entries) {
        [result addObject:@{
            @"codes": entry.codes ?: @[],
            @"content": entry.content ?: @"",
            @"keep": @(entry.keep),
            @"updatedAt": @(entry.updatedAt),
        }];
    }
    return result;
}

+ (NSDictionary<NSString *, id> *)keyboardLayoutPayload {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    [storage reloadFromDefaults];
    return @{
        @"keyboardType": @(storage.keyboardType),
        @"chineseKeyboardType": @(storage.chineseKeyboardType),
        @"keyboardHeight": @(storage.keyboardHeight),
        @"keyboardWidthRatio": @(storage.keyboardWidthRatio),
        @"keyboardOffsetRatio": @(storage.keyboardOffsetXRatio),
        @"oneHandedEnabled": @(storage.isOneHandedEnabled),
        @"oneHandedKeyboardHeight": @(storage.oneHandedKeyboardHeight),
        @"oneHandedWidthRatio": @(storage.oneHandedWidthRatio),
        @"oneHandedOffsetRatio": @(storage.oneHandedOffsetXRatio),
    };
}

+ (NSArray<NSString *> *)userDictUnitNamesAtRoot:(NSString *)root {
    NSMutableArray<NSString *> *units = [NSMutableArray array];
    if (root.length == 0) {
        return units;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *names = [fm contentsOfDirectoryAtPath:root error:nil] ?: @[];
    for (NSString *name in names) {
        if ([name rangeOfString:@".userdb"].location == NSNotFound || !YYIUserDictIsSafeSegment(name)) {
            continue;
        }
        BOOL isDirectory = NO;
        if ([fm fileExistsAtPath:[root stringByAppendingPathComponent:name] isDirectory:&isDirectory] && isDirectory) {
            [units addObject:name];
        }
    }
    return [units sortedArrayUsingSelector:@selector(compare:)];
}

+ (BOOL)addUserDictToWriter:(YYIBackupZipWriter *)writer error:(NSError * _Nullable * _Nullable)error {
    NSString *root = [YYIGroupFileManager rimeUserDataPath].path;
    if (root.length == 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorReadFailed, @"无法访问共享用户数据目录");
        }
        return NO;
    }
    NSArray<NSString *> *units = [self userDictUnitNamesAtRoot:root];
    for (NSString *unit in units) {
        NSString *unitRoot = [root stringByAppendingPathComponent:unit];
        NSString *zipPrefix = [NSString stringWithFormat:@"user_dict/rime/%@", unit];
        if (![self addDirectoryContentsAtPath:unitRoot zipPrefix:zipPrefix writer:writer error:error]) {
            return NO;
        }
    }
    return YES;
}

+ (BOOL)addDirectoryContentsAtPath:(NSString *)directory
                         zipPrefix:(NSString *)zipPrefix
                            writer:(YYIBackupZipWriter *)writer
                             error:(NSError * _Nullable * _Nullable)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *names = [fm contentsOfDirectoryAtPath:directory error:nil] ?: @[];
    names = [names sortedArrayUsingSelector:@selector(compare:)];
    for (NSString *name in names) {
        if (!YYIUserDictIsSafeSegment(name)) {
            continue;
        }
        NSString *itemPath = [directory stringByAppendingPathComponent:name];
        BOOL isDirectory = NO;
        if (![fm fileExistsAtPath:itemPath isDirectory:&isDirectory]) {
            continue;
        }
        NSString *entryName = [zipPrefix stringByAppendingFormat:@"/%@", name];
        if (isDirectory) {
            if (![self addDirectoryContentsAtPath:itemPath zipPrefix:entryName writer:writer error:error]) {
                return NO;
            }
            continue;
        }
        NSError *readError = nil;
        NSData *data = [NSData dataWithContentsOfFile:itemPath options:NSDataReadingMappedIfSafe error:&readError];
        if (!data) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorReadFailed,
                                            [NSString stringWithFormat:@"读取用户词库文件失败：%@ %@",
                                                                       name, readError.localizedDescription ?: @""]);
            }
            return NO;
        }
        if (![writer addData:data name:entryName error:error]) {
            return NO;
        }
    }
    return YES;
}

+ (BOOL)exportToURL:(NSURL *)destinationURL
            modules:(NSSet<NSNumber *> *)modules
              error:(NSError * _Nullable * _Nullable)error {
    if (modules.count == 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorNothingSelected, @"请至少选择一项");
        }
        return NO;
    }
    if (![self validateFullAccessForModules:modules error:error]) {
        return NO;
    }
    BOOL needsEngineFiles = [modules containsObject:@(YYIBackupModulePhrases)] ||
                            [modules containsObject:@(YYIBackupModuleUserDict)];
    if (needsEngineFiles && [YYIUserDataLockProbe isBusy]) {
        if (error) {
            *error = [YYIUserDataLockProbe busyError];
        }
        return NO;
    }

    YYIBackupZipWriter *writer = [[YYIBackupZipWriter alloc] initWithURL:destinationURL];
    if (!writer) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"无法创建临时备份文件");
        }
        return NO;
    }

    NSMutableArray<NSString *> *moduleIdentifiers = [NSMutableArray array];
    NSError *localError = nil;
    for (NSNumber *number in [self allModules]) {
        if (![modules containsObject:number]) {
            continue;
        }
        YYIBackupModule module = (YYIBackupModule)number.integerValue;
        [moduleIdentifiers addObject:[self identifierForModule:module]];

        switch (module) {
            case YYIBackupModuleSettings: {
                NSData *data = [self jsonDataForObject:[self settingsPayload] error:&localError];
                if (!data || ![writer addData:data name:@"settings.json" error:&localError]) {
                    break;
                }
                continue;
            }
            case YYIBackupModulePhrases: {
                NSArray<NSDictionary *> *entries = [self phrasesPayloadWithError:&localError];
                if (!entries) {
                    break;
                }
                NSData *data = [self jsonDataForObject:@{@"entries": entries} error:&localError];
                if (!data || ![writer addData:data name:@"phrases.json" error:&localError]) {
                    break;
                }
                continue;
            }
            case YYIBackupModuleUserDict: {
                if (![self addUserDictToWriter:writer error:&localError]) {
                    break;
                }
                continue;
            }
            case YYIBackupModuleKeyboardLayout: {
                NSData *data = [self jsonDataForObject:[self keyboardLayoutPayload] error:&localError];
                if (!data || ![writer addData:data name:@"keyboard_layout.json" error:&localError]) {
                    break;
                }
                continue;
            }
            case YYIBackupModuleClipboard: {
                NSData *data = [self jsonDataForObject:[self clipboardPayload] error:&localError];
                if (!data || ![writer addData:data name:@"clipboard.json" error:&localError]) {
                    break;
                }
                continue;
            }
        }
        if (localError) {
            [[NSFileManager defaultManager] removeItemAtURL:destinationURL error:nil];
            if (error) {
                *error = localError;
            }
            return NO;
        }
    }

    NSBundle *bundle = [NSBundle mainBundle];
    NSString *buildVersion = [bundle objectForInfoDictionaryKey:@"CFBundleVersion"];
    NSDictionary *metadata = @{
        @"packageName": bundle.bundleIdentifier ?: @"",
        @"versionCode": @([buildVersion longLongValue]),
        @"versionName": [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"",
        @"exportTime": @((long long)([[NSDate date] timeIntervalSince1970] * 1000.0)),
        @"formatVersion": @2,
        @"modules": moduleIdentifiers,
    };
    NSData *metadataData = [self jsonDataForObject:metadata error:&localError];
    if (!metadataData || ![writer addData:metadataData name:@"metadata.json" error:&localError] || ![writer finish:&localError]) {
        [[NSFileManager defaultManager] removeItemAtURL:destinationURL error:nil];
        if (error) {
            *error = localError ?: YYIBackupMakeError(YYIBackupErrorWriteFailed, @"写入备份失败");
        }
        return NO;
    }
    return YES;
}

@end

#pragma mark - ZIP 读取（Store + Deflate）

static uint16_t YYIReadUInt16At(const uint8_t *bytes, NSUInteger offset) {
    return (uint16_t)(bytes[offset] | ((uint16_t)bytes[offset + 1] << 8));
}

static uint32_t YYIReadUInt32At(const uint8_t *bytes, NSUInteger offset) {
    return (uint32_t)bytes[offset] |
           ((uint32_t)bytes[offset + 1] << 8) |
           ((uint32_t)bytes[offset + 2] << 16) |
           ((uint32_t)bytes[offset + 3] << 24);
}

static BOOL YYIStringIsSafeRelativePath(NSString *path) {
    if (path.length == 0) {
        return NO;
    }
    if ([path hasPrefix:@"/"] || [path containsString:@"\\"] || [path containsString:@":"]) {
        return NO;
    }
    if ([path rangeOfCharacterFromSet:[NSCharacterSet controlCharacterSet]].location != NSNotFound) {
        return NO;
    }
    for (NSString *component in [path componentsSeparatedByString:@"/"]) {
        if (component.length == 0 || [component isEqualToString:@"."] || [component isEqualToString:@".."]) {
            return NO;
        }
    }
    return YES;
}

static BOOL YYIZipEntryNameIsSafe(NSString *name) {
    if (name.length == 0) {
        return NO;
    }
    NSString *trimmed = [name hasSuffix:@"/"] ? [name substringToIndex:name.length - 1] : name;
    return YYIStringIsSafeRelativePath(trimmed);
}

@interface YYIBackupZipEntry : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) uint16_t method;
@property (nonatomic, assign) uint32_t crc32;
@property (nonatomic, assign) uint32_t compressedSize;
@property (nonatomic, assign) uint32_t uncompressedSize;
@property (nonatomic, assign) uint32_t localHeaderOffset;
@end

@implementation YYIBackupZipEntry
@end

@interface YYIBackupZipReader : NSObject
@property (nonatomic, strong, readonly) NSData *data;
@property (nonatomic, copy, readonly) NSArray<YYIBackupZipEntry *> *entries;
@property (nonatomic, copy, readonly) NSDictionary<NSString *, YYIBackupZipEntry *> *entriesByName;
- (nullable instancetype)initWithURL:(NSURL *)url error:(NSError * _Nullable * _Nullable)error;
- (nullable NSData *)dataForEntry:(YYIBackupZipEntry *)entry error:(NSError * _Nullable * _Nullable)error;
@end

@interface YYIBackupZipReader ()
@property (nonatomic, strong, readwrite) NSData *data;
@property (nonatomic, copy, readwrite) NSArray<YYIBackupZipEntry *> *entries;
@property (nonatomic, copy, readwrite) NSDictionary<NSString *, YYIBackupZipEntry *> *entriesByName;
- (BOOL)parseData:(NSData *)data error:(NSError * _Nullable * _Nullable)error;
@end

@implementation YYIBackupZipReader

- (nullable instancetype)initWithURL:(NSURL *)url error:(NSError * _Nullable * _Nullable)error {
    self = [super init];
    if (!self) {
        return nil;
    }
    NSError *readError = nil;
    NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:&readError];
    if (!data) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorReadFailed,
                                        [NSString stringWithFormat:@"无法读取备份文件：%@", readError.localizedDescription ?: url.lastPathComponent ?: @""]);
        }
        return nil;
    }
    if (![self parseData:data error:error]) {
        return nil;
    }
    return self;
}

- (BOOL)parseData:(NSData *)data error:(NSError * _Nullable * _Nullable)error {
    NSUInteger length = data.length;
    if (length < 22) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"不是有效的 zip 备份文件");
        }
        return NO;
    }
    const uint8_t *bytes = data.bytes;
    NSUInteger searchMin = length > (22 + 0xFFFF) ? length - 22 - 0xFFFF : 0;
    NSInteger eocdOffset = -1;
    for (NSInteger i = (NSInteger)(length - 22); i >= (NSInteger)searchMin; i--) {
        NSUInteger offset = (NSUInteger)i;
        if (YYIReadUInt32At(bytes, offset) != 0x06054b50u) {
            continue;
        }
        uint16_t commentLength = YYIReadUInt16At(bytes, offset + 20);
        if (offset + 22 + commentLength == length) {
            eocdOffset = i;
            break;
        }
    }
    if (eocdOffset < 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"不是有效的 zip 备份文件");
        }
        return NO;
    }

    NSUInteger eocd = (NSUInteger)eocdOffset;
    uint16_t diskNumber = YYIReadUInt16At(bytes, eocd + 4);
    uint16_t cdStartDisk = YYIReadUInt16At(bytes, eocd + 6);
    uint16_t entriesOnDisk = YYIReadUInt16At(bytes, eocd + 8);
    uint16_t totalEntries = YYIReadUInt16At(bytes, eocd + 10);
    uint32_t cdSize = YYIReadUInt32At(bytes, eocd + 12);
    uint32_t cdOffset = YYIReadUInt32At(bytes, eocd + 16);
    if (diskNumber != 0 || cdStartDisk != 0 || entriesOnDisk != totalEntries) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"不支持分卷 zip 备份文件");
        }
        return NO;
    }
    if (totalEntries == 0xFFFF || cdSize == 0xFFFFFFFFu || cdOffset == 0xFFFFFFFFu) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorUnsupportedFormat, @"不支持 zip64 格式的备份文件");
        }
        return NO;
    }
    if ((uint64_t)cdOffset + cdSize > length) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 中央目录损坏");
        }
        return NO;
    }
    if ((uint64_t)totalEntries * 46 > cdSize) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 中央目录损坏");
        }
        return NO;
    }

    NSUInteger cursor = cdOffset;
    NSUInteger cdEnd = (NSUInteger)cdOffset + cdSize;
    NSMutableArray<YYIBackupZipEntry *> *entries = [NSMutableArray arrayWithCapacity:totalEntries];
    NSMutableDictionary<NSString *, YYIBackupZipEntry *> *entriesByName = [NSMutableDictionary dictionaryWithCapacity:totalEntries];
    for (NSUInteger i = 0; i < totalEntries; i++) {
        if (cursor + 46 > cdEnd || YYIReadUInt32At(bytes, cursor) != 0x02014b50u) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 中央目录损坏");
            }
            return NO;
        }
        uint16_t flags = YYIReadUInt16At(bytes, cursor + 8);
        uint16_t method = YYIReadUInt16At(bytes, cursor + 10);
        uint32_t crc = YYIReadUInt32At(bytes, cursor + 16);
        uint32_t compressedSize = YYIReadUInt32At(bytes, cursor + 20);
        uint32_t uncompressedSize = YYIReadUInt32At(bytes, cursor + 24);
        uint16_t nameLength = YYIReadUInt16At(bytes, cursor + 28);
        uint16_t extraLength = YYIReadUInt16At(bytes, cursor + 30);
        uint16_t commentLength = YYIReadUInt16At(bytes, cursor + 32);
        uint16_t diskStart = YYIReadUInt16At(bytes, cursor + 34);
        uint32_t localHeaderOffset = YYIReadUInt32At(bytes, cursor + 42);
        if (flags & 0x0001) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorUnsupportedFormat, @"不支持加密的备份文件");
            }
            return NO;
        }
        if (method != 0 && method != 8) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorUnsupportedFormat, @"备份文件使用了不支持的压缩方式");
            }
            return NO;
        }
        if (compressedSize == 0xFFFFFFFFu || uncompressedSize == 0xFFFFFFFFu || localHeaderOffset == 0xFFFFFFFFu) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorUnsupportedFormat, @"不支持 zip64 格式的备份文件");
            }
            return NO;
        }
        if (diskStart != 0) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"不支持分卷 zip 备份文件");
            }
            return NO;
        }
        NSUInteger nameStart = cursor + 46;
        if (nameStart > cdEnd || nameLength > cdEnd - nameStart) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 中央目录损坏");
            }
            return NO;
        }
        NSUInteger entryEnd = nameStart + nameLength + extraLength + commentLength;
        if (entryEnd > cdEnd || entryEnd < nameStart) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 中央目录损坏");
            }
            return NO;
        }
        NSString *name = [[NSString alloc] initWithBytes:bytes + nameStart
                                                  length:nameLength
                                                encoding:NSUTF8StringEncoding];
        if (name.length == 0 || !YYIZipEntryNameIsSafe(name)) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"备份文件包含非法路径");
            }
            return NO;
        }
        if ((uint64_t)uncompressedSize > kMaxZipEntryUncompressedSize) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"备份文件包含过大的条目，无法导入");
            }
            return NO;
        }
        if (![name hasSuffix:@"/"]) {
            if (entriesByName[name] != nil) {
                if (error) {
                    *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"备份文件包含重复条目");
                }
                return NO;
            }
            YYIBackupZipEntry *entry = [[YYIBackupZipEntry alloc] init];
            entry.name = name;
            entry.method = method;
            entry.crc32 = crc;
            entry.compressedSize = compressedSize;
            entry.uncompressedSize = uncompressedSize;
            entry.localHeaderOffset = localHeaderOffset;
            [entries addObject:entry];
            entriesByName[name] = entry;
        }
        cursor = entryEnd;
    }

    self.data = data;
    self.entries = entries;
    self.entriesByName = entriesByName;
    return YES;
}

- (nullable NSData *)dataForEntry:(YYIBackupZipEntry *)entry error:(NSError * _Nullable * _Nullable)error {
    NSData *data = self.data;
    NSUInteger length = data.length;
    const uint8_t *bytes = data.bytes;
    uint64_t headerOffset = entry.localHeaderOffset;
    if (headerOffset > length || length - headerOffset < 30) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 本地文件头损坏");
        }
        return nil;
    }
    NSUInteger localOffset = (NSUInteger)headerOffset;
    if (YYIReadUInt32At(bytes, localOffset) != 0x04034b50u) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 本地文件头损坏");
        }
        return nil;
    }
    uint16_t flags = YYIReadUInt16At(bytes, localOffset + 6);
    uint16_t method = YYIReadUInt16At(bytes, localOffset + 8);
    uint16_t nameLength = YYIReadUInt16At(bytes, localOffset + 26);
    uint16_t extraLength = YYIReadUInt16At(bytes, localOffset + 28);
    if ((flags & 0x0001) || method != entry.method) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorUnsupportedFormat, @"备份文件条目格式不受支持");
        }
        return nil;
    }
    uint64_t nameStart = headerOffset + 30;
    uint64_t dataStart = nameStart + nameLength + extraLength;
    if (dataStart > length || entry.compressedSize > length - (NSUInteger)dataStart) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 条目数据损坏");
        }
        return nil;
    }
    NSString *localName = [[NSString alloc] initWithBytes:bytes + (NSUInteger)nameStart
                                                   length:nameLength
                                                 encoding:NSUTF8StringEncoding];
    if (![localName isEqualToString:entry.name]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 条目名称不一致");
        }
        return nil;
    }

    if (method == 0) {
        if (entry.compressedSize != entry.uncompressedSize) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"zip 条目大小不一致");
            }
            return nil;
        }
        NSData *output = [data subdataWithRange:NSMakeRange((NSUInteger)dataStart, entry.compressedSize)];
        if (output.length != entry.uncompressedSize || YYICRC32(output) != entry.crc32) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive,
                                            [NSString stringWithFormat:@"备份条目 %@ 校验失败", entry.name]);
            }
            return nil;
        }
        return output;
    }

    z_stream stream;
    memset(&stream, 0, sizeof(stream));
    if (inflateInit2(&stream, -MAX_WBITS) != Z_OK) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorReadFailed, @"解压备份文件失败");
        }
        return nil;
    }
    stream.next_in = (Bytef *)(uintptr_t)(bytes + (NSUInteger)dataStart);
    stream.avail_in = (uInt)entry.compressedSize;
    NSMutableData *output = [NSMutableData data];
    uint8_t chunk[64 * 1024];
    int status = Z_OK;
    while (status == Z_OK) {
        stream.next_out = chunk;
        stream.avail_out = (uInt)sizeof(chunk);
        status = inflate(&stream, Z_NO_FLUSH);
        if (status != Z_OK && status != Z_STREAM_END) {
            break;
        }
        size_t produced = sizeof(chunk) - stream.avail_out;
        if (output.length + produced > entry.uncompressedSize) {
            status = Z_DATA_ERROR;
            break;
        }
        if (produced > 0) {
            [output appendBytes:chunk length:produced];
        }
        if (status == Z_STREAM_END) {
            break;
        }
        if (produced == 0 && stream.avail_in == 0) {
            status = Z_BUF_ERROR;
            break;
        }
    }
    uInt remainingInput = stream.avail_in;
    inflateEnd(&stream);
    if (status != Z_STREAM_END || remainingInput != 0 ||
        output.length != entry.uncompressedSize || YYICRC32(output) != entry.crc32) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive,
                                        [NSString stringWithFormat:@"备份条目 %@ 校验失败", entry.name]);
        }
        return nil;
    }
    return [output copy];
}

@end

#pragma mark - 导入数据校验

static BOOL YYISettingDoubleValue(NSDictionary *dict, NSString *key, double *outValue) {
    id item = dict[key];
    if (![item isKindOfClass:[NSDictionary class]]) {
        return NO;
    }
    NSDictionary *wrapper = item;
    id type = wrapper[@"type"];
    id value = wrapper[@"value"];
    if (![type isKindOfClass:[NSString class]]) {
        return NO;
    }
    double result = 0;
    if ([type isEqualToString:@"string"]) {
        if (![value isKindOfClass:[NSString class]]) {
            return NO;
        }
        NSString *trimmed = [(NSString *)value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length == 0) {
            return NO;
        }
        NSScanner *scanner = [NSScanner scannerWithString:trimmed];
        if (![scanner scanDouble:&result] || !scanner.isAtEnd) {
            return NO;
        }
    } else if ([type isEqualToString:@"int"] || [type isEqualToString:@"long"] || [type isEqualToString:@"float"]) {
        if (![value isKindOfClass:[NSNumber class]]) {
            return NO;
        }
        result = [(NSNumber *)value doubleValue];
    } else {
        return NO;
    }
    if (!isfinite(result)) {
        return NO;
    }
    if (outValue) {
        *outValue = result;
    }
    return YES;
}

static NSNumber *YYISettingBoolValue(NSDictionary *dict, NSString *key) {
    id item = dict[key];
    if (![item isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    NSDictionary *wrapper = item;
    id type = wrapper[@"type"];
    id value = wrapper[@"value"];
    if (![type isKindOfClass:[NSString class]] || ![(NSString *)type isEqualToString:@"boolean"] ||
        ![value isKindOfClass:[NSNumber class]]) {
        return nil;
    }
    return @([(NSNumber *)value boolValue]);
}

static NSDictionary<NSString *, id> *YYIValidatedSettingsPayload(id payload) {
    NSMutableDictionary<NSString *, id> *result = [NSMutableDictionary dictionary];
    if (![payload isKindOfClass:[NSDictionary class]]) {
        return result;
    }
    NSDictionary *dict = payload;
    NSArray<NSString *> *boolKeys = @[
        YYISettingKeyChineseJianFanEnable,
        YYISettingKeyChineseExtendedCharsetEnable,
        YYISettingKeyChineseAssociationEnable,
        YYISettingKeyChineseAssociationDateEnable,
        YYISettingKeySpaceThinkEnable,
        YYISettingKeyCnEnInputEnable,
        YYISettingKeySearchEnglishCellEnable,
        YYISettingKeyAbcSpaceAutoEnable,
        YYISettingKeyEmojiInputEnable,
        YYISettingKeyKeyboardMnemonicShowEnable,
        YYISettingKeySpaceSwipeMoveCursor,
        YYISettingKeyKeyboardBalloonShowEnable,
        YYISettingKeyLx17WithLeftPrefixEnable,
        YYISettingKeyKeyPressSoundEnable,
        YYISettingKeyKeyPressVibrationEnable,
    ];
    for (NSString *key in boolKeys) {
        NSNumber *value = YYISettingBoolValue(dict, key);
        if (value) {
            result[key] = value;
        }
    }
    id item = dict[YYISettingKeyDoublePinyinSchemaMode];
    if ([item isKindOfClass:[NSDictionary class]]) {
        NSDictionary *wrapper = item;
        id type = wrapper[@"type"];
        id value = wrapper[@"value"];
        if ([type isKindOfClass:[NSString class]] && [(NSString *)type isEqualToString:@"string"] &&
            [value isKindOfClass:[NSString class]] &&
            [[YYIKBSettingModel doublePinyinSchemaIdentifiers] containsObject:value]) {
            result[YYISettingKeyDoublePinyinSchemaMode] = value;
        }
    }
    double speedValue = 0;
    if (YYISettingDoubleValue(dict, YYISettingKeySwipeMoveCursorSpeed, &speedValue)) {
        NSInteger speed = (NSInteger)lround(speedValue);
        if (speed >= 1 && speed <= 50) {
            result[YYISettingKeySwipeMoveCursorSpeed] = @(speed);
        }
    }
    double longPressTimeoutValue = 0;
    if (YYISettingDoubleValue(dict, YYISettingKeyLongPressTimeout, &longPressTimeoutValue)) {
        NSInteger longPressTimeout = (NSInteger)lround(longPressTimeoutValue);
        if (longPressTimeout >= 100 && longPressTimeout <= 700 &&
            fabs(longPressTimeoutValue - (double)longPressTimeout) < 0.001) {
            result[YYISettingKeyLongPressTimeout] = @(longPressTimeout);
        }
    }
    double sizeValue = 0;
    if (YYISettingDoubleValue(dict, YYISettingKeyCandidateSize, &sizeValue)) {
        static const NSInteger kCandidateSizes[5] = {18, 21, 24, 30, 40};
        for (int i = 0; i < 5; i++) {
            if (fabs(sizeValue - (double)kCandidateSizes[i]) < 0.001) {
                result[YYISettingKeyCandidateSize] =
                    [NSString stringWithFormat:@"%ld", (long)kCandidateSizes[i]];
                break;
            }
        }
    }
    double soundLevelValue = 0;
    if (YYISettingDoubleValue(dict, YYISettingKeyKeyPressSoundLevel, &soundLevelValue)) {
        NSInteger soundLevel = (NSInteger)lround(soundLevelValue);
        if (soundLevel >= 0 && soundLevel <= 100 && fabs(soundLevelValue - (double)soundLevel) < 0.001) {
            result[YYISettingKeyKeyPressSoundLevel] = @(soundLevel);
        }
    }
    double vibrationLevelValue = 0;
    if (YYISettingDoubleValue(dict, YYISettingKeyKeyPressVibrationLevel, &vibrationLevelValue)) {
        NSInteger vibrationLevel = (NSInteger)lround(vibrationLevelValue);
        if (vibrationLevel >= 1 && vibrationLevel <= 6 && fabs(vibrationLevelValue - (double)vibrationLevel) < 0.001) {
            result[YYISettingKeyKeyPressVibrationLevel] = @(vibrationLevel);
        }
    }
    return result;
}

static NSArray<NSDictionary *> *YYINormalizedClipboardEntries(id payload) {
    NSMutableArray<NSDictionary *> *result = [NSMutableArray array];
    if (![payload isKindOfClass:[NSDictionary class]]) {
        return result;
    }
    id rawEntries = ((NSDictionary *)payload)[@"entries"];
    if (![rawEntries isKindOfClass:[NSArray class]]) {
        return result;
    }
    for (id raw in (NSArray *)rawEntries) {
        if (![raw isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *entry = raw;
        id content = entry[@"content"];
        if (![content isKindOfClass:[NSString class]] || [(NSString *)content length] == 0) {
            continue;
        }
        long long time = 0;
        id rawTime = entry[@"time"];
        if ([rawTime isKindOfClass:[NSNumber class]]) {
            time = [rawTime longLongValue];
        }
        [result addObject:@{@"content": content, @"time": @(time)}];
    }
    return result;
}

static NSArray<YYIPhraseFileEntry *> *YYINormalizedPhraseEntries(id payload) {
    if (![payload isKindOfClass:[NSDictionary class]]) {
        return @[];
    }
    id rawEntries = ((NSDictionary *)payload)[@"entries"];
    if (![rawEntries isKindOfClass:[NSArray class]]) {
        return @[];
    }
    NSMutableArray<YYIPhraseFileEntry *> *rawList = [NSMutableArray array];
    for (id raw in (NSArray *)rawEntries) {
        if (![raw isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *item = raw;
        id content = item[@"content"];
        id codes = item[@"codes"];
        if (![content isKindOfClass:[NSString class]] || ![codes isKindOfClass:[NSArray class]]) {
            continue;
        }
        YYIPhraseFileEntry *entry = [YYIPhraseFileEntry new];
        entry.content = content;
        entry.codes = codes;
        BOOL keep = NO;
        if (!YYIJSONBoolValue(item[@"keep"], &keep)) {
            keep = NO;
        }
        entry.keep = keep;
        double updatedAt = 0;
        if (YYIJSONNumberValue(item[@"updatedAt"], &updatedAt) && updatedAt > 0) {
            entry.updatedAt = (long long)llround(updatedAt);
        }
        [rawList addObject:entry];
    }
    return [YYIPhraseFileStore normalizedEntries:rawList];
}

static NSDictionary<NSString *, id> *YYIValidatedKeyboardLayout(id payload) {
    NSMutableDictionary<NSString *, id> *result = [NSMutableDictionary dictionary];
    if (![payload isKindOfClass:[NSDictionary class]]) {
        return result;
    }
    NSDictionary *dict = payload;
    NSInteger integerValue = 0;
    if (YYIJSONIntegerValue(dict[@"keyboardType"],
                            YYIDefaultKeyboardTypeNineZh,
                            YYIDefaultKeyboardTypeStroke,
                            &integerValue)) {
        result[@"keyboardType"] = @(integerValue);
    }
    if (YYIJSONIntegerValue(dict[@"chineseKeyboardType"],
                            YYIDefaultKeyboardTypeNineZh,
                            YYIDefaultKeyboardTypeStroke,
                            &integerValue)) {
        result[@"chineseKeyboardType"] = @(integerValue);
    }
    double number = 0;
    if (YYIJSONNumberValue(dict[@"keyboardHeight"], &number)) {
        result[@"keyboardHeight"] = @(MIN(MAX(number, kBackupMinKeyboardHeight), kBackupMaxKeyboardHeight));
    }
    if (YYIJSONNumberValue(dict[@"keyboardWidthRatio"], &number)) {
        result[@"keyboardWidthRatio"] = @(MIN(MAX(number, kBackupMinKeyboardWidthRatio), kBackupMaxWidthRatio));
    }
    if (YYIJSONNumberValue(dict[@"keyboardOffsetRatio"], &number)) {
        result[@"keyboardOffsetRatio"] = @(MIN(MAX(number, kBackupMinOffsetRatio), kBackupMaxOffsetRatio));
    }
    BOOL flag = NO;
    if (YYIJSONBoolValue(dict[@"oneHandedEnabled"], &flag)) {
        result[@"oneHandedEnabled"] = @(flag);
    }
    if (YYIJSONNumberValue(dict[@"oneHandedKeyboardHeight"], &number)) {
        result[@"oneHandedKeyboardHeight"] = @(MIN(MAX(number, kBackupMinKeyboardHeight), kBackupMaxKeyboardHeight));
    }
    if (YYIJSONNumberValue(dict[@"oneHandedWidthRatio"], &number)) {
        result[@"oneHandedWidthRatio"] = @(MIN(MAX(number, kBackupMinOneHandedWidthRatio), kBackupMaxWidthRatio));
    }
    if (YYIJSONNumberValue(dict[@"oneHandedOffsetRatio"], &number)) {
        result[@"oneHandedOffsetRatio"] = @(MIN(MAX(number, kBackupMinOffsetRatio), kBackupMaxOffsetRatio));
    }
    return result;
}

static NSDictionary<NSString *, NSArray<YYIBackupZipEntry *> *> *YYIUserDictZipUnits(YYIBackupZipReader *reader) {
    NSString *prefix = @"user_dict/rime/";
    NSMutableDictionary<NSString *, NSMutableArray<YYIBackupZipEntry *> *> *groups = [NSMutableDictionary dictionary];
    for (YYIBackupZipEntry *entry in reader.entries) {
        if (![entry.name hasPrefix:prefix]) {
            continue;
        }
        NSString *rest = [entry.name substringFromIndex:prefix.length];
        NSRange slashRange = [rest rangeOfString:@"/"];
        if (slashRange.location == NSNotFound) {
            continue;
        }
        NSString *unit = [rest substringToIndex:slashRange.location];
        NSString *relative = [rest substringFromIndex:slashRange.location + 1];
        if (relative.length == 0 ||
            [unit rangeOfString:@".userdb"].location == NSNotFound ||
            !YYIUserDictIsSafeSegment(unit)) {
            continue;
        }
        BOOL safe = YES;
        for (NSString *component in [relative componentsSeparatedByString:@"/"]) {
            if (!YYIUserDictIsSafeSegment(component)) {
                safe = NO;
                break;
            }
        }
        if (!safe) {
            continue;
        }
        NSMutableArray<YYIBackupZipEntry *> *list = groups[unit];
        if (!list) {
            list = [NSMutableArray array];
            groups[unit] = list;
        }
        [list addObject:entry];
    }
    NSMutableDictionary<NSString *, NSArray<YYIBackupZipEntry *> *> *result =
        [NSMutableDictionary dictionaryWithCapacity:groups.count];
    for (NSString *unit in groups) {
        result[unit] = [groups[unit] copy];
    }
    return [result copy];
}

static id YYIJSONObjectFromEntry(YYIBackupZipReader *reader, NSString *name, NSError * _Nullable * _Nullable error) {
    YYIBackupZipEntry *entry = reader.entriesByName[name];
    if (!entry) {
        return nil;
    }
    NSData *data = [reader dataForEntry:entry error:error];
    if (!data) {
        return nil;
    }
    NSError *jsonError = nil;
    id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
    if (!object && error) {
        *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive,
                                    [NSString stringWithFormat:@"%@ 格式错误：%@", name, jsonError.localizedDescription ?: @"无法解析"]);
    }
    return object;
}

static NSDictionary<NSString *, id> *YYIJSONDictionaryFromEntry(YYIBackupZipReader *reader, NSString *name, NSError * _Nullable * _Nullable error) {
    id object = YYIJSONObjectFromEntry(reader, name, error);
    if (!object) {
        return nil;
    }
    if (![object isKindOfClass:[NSDictionary class]]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, [NSString stringWithFormat:@"%@ 格式错误", name]);
        }
        return nil;
    }
    return object;
}

#pragma mark - 导入会话

@interface YYIBackupImportSession ()
@property (nonatomic, readwrite) NSURL *archiveURL;
@property (nonatomic, readwrite) NSInteger formatVersion;
@property (nonatomic, readwrite, copy) NSString *packageName;
@property (nonatomic, readwrite, copy) NSString *versionName;
@property (nonatomic, readwrite) long long exportTime;
@property (nonatomic, readwrite, copy) NSArray<NSNumber *> *availableModules;
@property (nonatomic, strong) YYIBackupZipReader *reader;
@property (nonatomic, strong) NSDictionary<NSNumber *, NSNumber *> *moduleCounts;
@property (nonatomic, strong) NSDictionary<NSString *, id> *validatedSettings;
@property (nonatomic, strong) NSArray<YYIPhraseFileEntry *> *validatedPhrases;
@property (nonatomic, strong) NSDictionary<NSString *, NSArray<YYIBackupZipEntry *> *> *userDictEntries;
@property (nonatomic, copy) NSArray<NSString *> *userDictUnitOrder;
@property (nonatomic, strong) NSDictionary<NSString *, id> *validatedKeyboardLayout;
@property (nonatomic, strong) NSArray<NSDictionary *> *normalizedClipboard;
- (void)applyValidatedSettings;
- (void)applyValidatedKeyboardLayout;
- (BOOL)importPhrasesWithEntries:(NSArray<YYIPhraseFileEntry *> *)entries
                       overwrite:(BOOL)overwrite
                           error:(NSError * _Nullable * _Nullable)error;
- (BOOL)importUserDictWithEntries:(NSDictionary<NSString *, NSArray<YYIBackupZipEntry *> *> *)entries
                            order:(NSArray<NSString *> *)order
                        overwrite:(BOOL)overwrite
                            error:(NSError * _Nullable * _Nullable)error;
- (BOOL)importClipboardWithEntries:(NSArray<NSDictionary *> *)entries mode:(YYIImportMode)mode error:(NSError * _Nullable * _Nullable)error;
@end

@implementation YYIBackupImportSession

+ (nullable instancetype)inspectURL:(NSURL *)archiveURL error:(NSError * _Nullable * _Nullable)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    if (!archiveURL || ![archiveURL isFileURL] || ![fm fileExistsAtPath:archiveURL.path]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorReadFailed, @"备份文件不存在");
        }
        return nil;
    }
    NSError *localError = nil;
    YYIBackupZipReader *reader = [[YYIBackupZipReader alloc] initWithURL:archiveURL error:&localError];
    if (!reader) {
        if (error) {
            *error = localError;
        }
        return nil;
    }
    YYIBackupZipEntry *metaEntry = reader.entriesByName[@"metadata.json"];
    if (!metaEntry) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidMetadata, @"备份文件缺少 metadata.json");
        }
        return nil;
    }
    NSDictionary<NSString *, id> *metadata = YYIJSONDictionaryFromEntry(reader, @"metadata.json", &localError);
    if (!metadata) {
        if (error) {
            *error = localError ?: YYIBackupMakeError(YYIBackupErrorInvalidMetadata, @"metadata.json 格式错误");
        }
        return nil;
    }
    id versionValue = metadata[@"formatVersion"];
    if (![versionValue isKindOfClass:[NSNumber class]] || [(NSNumber *)versionValue integerValue] != 2) {
        NSString *message = @"仅支持 formatVersion 2 的备份文件";
        if (![versionValue isKindOfClass:[NSNumber class]] || [(NSNumber *)versionValue integerValue] < 2) {
            message = @"该备份为旧版格式，当前版本仅支持 formatVersion 2 的备份";
        } else if ([(NSNumber *)versionValue integerValue] > 2) {
            message = @"备份文件格式版本高于当前应用支持的版本，请升级应用后重试";
        }
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorUnsupportedFormat, message);
        }
        return nil;
    }
    id rawModules = metadata[@"modules"];
    if (![rawModules isKindOfClass:[NSArray class]]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorInvalidMetadata, @"metadata.json 缺少模块列表");
        }
        return nil;
    }
    NSMutableSet<NSString *> *declaredIds = [NSMutableSet set];
    for (id item in (NSArray *)rawModules) {
        if ([item isKindOfClass:[NSString class]]) {
            [declaredIds addObject:item];
        }
    }

    YYIBackupImportSession *session = [[YYIBackupImportSession alloc] init];
    session.archiveURL = archiveURL;
    session.formatVersion = 2;
    session.reader = reader;
    id packageName = metadata[@"packageName"];
    session.packageName = [packageName isKindOfClass:[NSString class]] ? packageName : @"";
    id versionName = metadata[@"versionName"];
    session.versionName = [versionName isKindOfClass:[NSString class]] ? versionName : @"";
    id exportTime = metadata[@"exportTime"];
    session.exportTime = [exportTime isKindOfClass:[NSNumber class]] ? [exportTime longLongValue] : 0;

    NSMutableArray<NSNumber *> *available = [NSMutableArray array];
    NSMutableDictionary<NSNumber *, NSNumber *> *counts = [NSMutableDictionary dictionary];
    for (NSNumber *number in [YYIUserDataBackupManager allModules]) {
        YYIBackupModule module = (YYIBackupModule)number.integerValue;
        NSString *identifier = [YYIUserDataBackupManager identifierForModule:module];
        if (![declaredIds containsObject:identifier]) {
            continue;
        }
        NSInteger count = 0;
        switch (module) {
            case YYIBackupModuleSettings: {
                NSDictionary<NSString *, id> *payload = YYIJSONDictionaryFromEntry(reader, @"settings.json", NULL);
                NSDictionary<NSString *, id> *validated = YYIValidatedSettingsPayload(payload);
                if (validated.count > 0) {
                    session.validatedSettings = validated;
                    count = (NSInteger)validated.count;
                }
                break;
            }
            case YYIBackupModulePhrases: {
                NSDictionary<NSString *, id> *payload = YYIJSONDictionaryFromEntry(reader, @"phrases.json", NULL);
                NSArray<YYIPhraseFileEntry *> *entries = YYINormalizedPhraseEntries(payload);
                if (entries.count > 0) {
                    session.validatedPhrases = entries;
                    count = (NSInteger)entries.count;
                }
                break;
            }
            case YYIBackupModuleUserDict: {
                NSDictionary<NSString *, NSArray<YYIBackupZipEntry *> *> *units = YYIUserDictZipUnits(reader);
                if (units.count > 0) {
                    session.userDictEntries = units;
                    session.userDictUnitOrder = [[units allKeys] sortedArrayUsingSelector:@selector(compare:)];
                    count = (NSInteger)session.userDictUnitOrder.count;
                }
                break;
            }
            case YYIBackupModuleKeyboardLayout: {
                NSDictionary<NSString *, id> *payload = YYIJSONDictionaryFromEntry(reader, @"keyboard_layout.json", NULL);
                NSDictionary<NSString *, id> *validated = YYIValidatedKeyboardLayout(payload);
                if (validated.count > 0) {
                    session.validatedKeyboardLayout = validated;
                    count = 1;
                }
                break;
            }
            case YYIBackupModuleClipboard: {
                NSDictionary<NSString *, id> *payload = YYIJSONDictionaryFromEntry(reader, @"clipboard.json", NULL);
                NSArray<NSDictionary *> *entries = YYINormalizedClipboardEntries(payload);
                if (entries.count > 0) {
                    session.normalizedClipboard = entries;
                    count = (NSInteger)entries.count;
                }
                break;
            }
        }
        if (count > 0) {
            [available addObject:number];
            counts[number] = @(count);
        }
    }
    if (available.count == 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorEmptyBackup, @"备份中没有可导入的数据");
        }
        return nil;
    }
    session.availableModules = [available copy];
    session.moduleCounts = [counts copy];
    return session;
}

- (NSInteger)entryCountForModule:(YYIBackupModule)module {
    return [self.moduleCounts[@(module)] integerValue];
}

- (BOOL)importModules:(NSSet<NSNumber *> *)modules mode:(YYIImportMode)mode error:(NSError * _Nullable * _Nullable)error {
    NSMutableSet<NSNumber *> *selected = [NSMutableSet setWithSet:modules ?: [NSSet set]];
    [selected intersectSet:[NSSet setWithArray:self.availableModules]];
    if (selected.count == 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorNothingSelected, @"请至少选择一项可导入的数据");
        }
        return NO;
    }
    if (![YYIUserDataBackupManager validateFullAccessForModules:selected error:error]) {
        return NO;
    }

    BOOL needsSettings = [selected containsObject:@(YYIBackupModuleSettings)];
    BOOL needsPhrases = [selected containsObject:@(YYIBackupModulePhrases)];
    BOOL needsUserDict = [selected containsObject:@(YYIBackupModuleUserDict)];
    BOOL needsKeyboardLayout = [selected containsObject:@(YYIBackupModuleKeyboardLayout)];
    BOOL needsClipboard = [selected containsObject:@(YYIBackupModuleClipboard)];

    // 先探锁再写任何模块，避免设置已落盘而用户词库被占用导致部分导入
    if ((needsPhrases || needsUserDict) && [YYIUserDataLockProbe isBusy]) {
        if (error) {
            *error = [YYIUserDataLockProbe busyError];
        }
        return NO;
    }

    NSError *localError = nil;
    if (needsSettings) {
        if (self.validatedSettings.count == 0) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"settings.json 数据缺失");
            }
            return NO;
        }
        [self applyValidatedSettings];
    }

    if (needsPhrases) {
        if (self.validatedPhrases.count == 0) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"phrases.json 数据缺失");
            }
            return NO;
        }
        if (![self importPhrasesWithEntries:self.validatedPhrases
                                  overwrite:mode == YYIImportModeOverwrite
                                      error:&localError]) {
            if (error) {
                *error = localError ?: YYIBackupMakeError(YYIBackupErrorWriteFailed, @"导入常用语失败");
            }
            return NO;
        }
    }

    if (needsUserDict) {
        if (self.userDictUnitOrder.count == 0) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"user_dict 数据缺失");
            }
            return NO;
        }
        if (![self importUserDictWithEntries:self.userDictEntries
                                       order:self.userDictUnitOrder
                                   overwrite:mode == YYIImportModeOverwrite
                                       error:&localError]) {
            if (error) {
                *error = localError ?: YYIBackupMakeError(YYIBackupErrorWriteFailed, @"导入自造词失败");
            }
            return NO;
        }
    }

    if (needsKeyboardLayout) {
        if (self.validatedKeyboardLayout.count == 0) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorInvalidArchive, @"keyboard_layout.json 数据缺失");
            }
            return NO;
        }
        [self applyValidatedKeyboardLayout];
    }

    if (needsClipboard) {
        if (![self importClipboardWithEntries:self.normalizedClipboard mode:mode error:&localError]) {
            if (error) {
                *error = localError ?: YYIBackupMakeError(YYIBackupErrorWriteFailed, @"导入剪贴板失败");
            }
            return NO;
        }
    }

    return YES;
}

- (void)applyValidatedSettings {
    YYILocalStorageManager *storage = [YYILocalStorageManager share];
    NSDictionary<NSString *, id> *values = self.validatedSettings ?: @{};
    YYIKBSettingModel *model = [storage inputSetting];
    if (model) {
        id value = values[YYISettingKeyChineseJianFanEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.jianFanChange = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyChineseExtendedCharsetEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.extendedCharset = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyChineseAssociationEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.chineseThink = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyChineseAssociationDateEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.datePredict = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeySpaceThinkEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.spaceThink = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyCnEnInputEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.cnEnInput = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeySearchEnglishCellEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.searchEnglishCell = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyAbcSpaceAutoEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.abcSpaceAuto = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyEmojiInputEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.showEmoji = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyDoublePinyinSchemaMode];
        if ([value isKindOfClass:[NSString class]]) {
            model.doublePinyinSchema = value;
        }
        value = values[YYISettingKeyKeyboardMnemonicShowEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.doublePinyinMnemonic = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeySpaceSwipeMoveCursor];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.spaceSwipeMoveCursor = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeySwipeMoveCursorSpeed];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.spaceSwipeMoveCursorSpeed = [(NSNumber *)value integerValue];
        }
        value = values[YYISettingKeyKeyboardBalloonShowEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.keyboardBalloonShow = [(NSNumber *)value boolValue];
        }
        value = values[YYISettingKeyLongPressTimeout];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.longPressTimeout = [(NSNumber *)value integerValue];
        }
        value = values[YYISettingKeyLx17WithLeftPrefixEnable];
        if ([value isKindOfClass:[NSNumber class]]) {
            model.lx17WithLeftPrefix = [(NSNumber *)value boolValue];
        }
        [storage saveInputSetting:model];
    }
    id size = values[YYISettingKeyCandidateSize];
    if ([size isKindOfClass:[NSString class]]) {
        storage.candidateFontSize = [(NSString *)size floatValue];
    }
    id soundEnable = values[YYISettingKeyKeyPressSoundEnable];
    if ([soundEnable isKindOfClass:[NSNumber class]]) {
        storage.keyPressSoundEnable = [(NSNumber *)soundEnable boolValue];
    }
    id soundLevel = values[YYISettingKeyKeyPressSoundLevel];
    if ([soundLevel isKindOfClass:[NSNumber class]]) {
        storage.keyPressSoundLevel = [(NSNumber *)soundLevel integerValue];
    }
    id vibrationEnable = values[YYISettingKeyKeyPressVibrationEnable];
    if ([vibrationEnable isKindOfClass:[NSNumber class]]) {
        storage.keyPressVibrationEnable = [(NSNumber *)vibrationEnable boolValue];
    }
    id vibrationLevel = values[YYISettingKeyKeyPressVibrationLevel];
    if ([vibrationLevel isKindOfClass:[NSNumber class]]) {
        storage.keyPressVibrationLevel = [(NSNumber *)vibrationLevel integerValue];
    }
}

- (void)applyValidatedKeyboardLayout {
    NSDictionary<NSString *, id> *values = self.validatedKeyboardLayout ?: @{};
    if (values.count == 0) {
        return;
    }
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    // 先读回共享 defaults 的最新值，备份里缺失的字段保持本机当前值
    [storage reloadFromDefaults];
    BOOL needsGeometrySave = NO;
    id value = values[@"keyboardType"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.keyboardType = [(NSNumber *)value integerValue];
    }
    value = values[@"chineseKeyboardType"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.chineseKeyboardType = [(NSNumber *)value integerValue];
    }
    value = values[@"keyboardHeight"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.keyboardHeight = (CGFloat)[(NSNumber *)value doubleValue];
        needsGeometrySave = YES;
    }
    value = values[@"keyboardWidthRatio"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.keyboardWidthRatio = (CGFloat)[(NSNumber *)value doubleValue];
        needsGeometrySave = YES;
    }
    value = values[@"keyboardOffsetRatio"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.keyboardOffsetXRatio = (CGFloat)[(NSNumber *)value doubleValue];
        needsGeometrySave = YES;
    }
    value = values[@"oneHandedEnabled"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.oneHandedEnabled = [(NSNumber *)value boolValue];
        needsGeometrySave = YES;
    }
    value = values[@"oneHandedKeyboardHeight"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.oneHandedKeyboardHeight = (CGFloat)[(NSNumber *)value doubleValue];
        needsGeometrySave = YES;
    }
    value = values[@"oneHandedWidthRatio"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.oneHandedWidthRatio = (CGFloat)[(NSNumber *)value doubleValue];
        needsGeometrySave = YES;
    }
    value = values[@"oneHandedOffsetRatio"];
    if ([value isKindOfClass:[NSNumber class]]) {
        storage.oneHandedOffsetXRatio = (CGFloat)[(NSNumber *)value doubleValue];
        needsGeometrySave = YES;
    }
    if (needsGeometrySave) {
        [storage saveGeometry];
    }
}

- (BOOL)importPhrasesWithEntries:(NSArray<YYIPhraseFileEntry *> *)entries
                       overwrite:(BOOL)overwrite
                           error:(NSError * _Nullable * _Nullable)error {
    if (entries.count == 0) {
        return YES;
    }
    NSString *path = [YYIPhraseFileStore defaultFilePath];
    if (path.length == 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"无法访问共享用户数据目录");
        }
        return NO;
    }
    NSError *applyError = nil;
    NSInteger written = [YYIPhraseFileStore applyEntries:entries
                                                   toPath:path
                                                overwrite:overwrite
                                                    error:&applyError];
    if (written < 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed,
                                        applyError.localizedDescription ?: @"写入常用语失败");
        }
        return NO;
    }
    return YES;
}

- (BOOL)importUserDictWithEntries:(NSDictionary<NSString *, NSArray<YYIBackupZipEntry *> *> *)entries
                            order:(NSArray<NSString *> *)order
                        overwrite:(BOOL)overwrite
                            error:(NSError * _Nullable * _Nullable)error {
    if (order.count == 0) {
        return YES;
    }
    NSString *destRoot = [YYIGroupFileManager rimeUserDataPath].path;
    if (destRoot.length == 0) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"无法访问共享用户数据目录");
        }
        return NO;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    NSError *opError = nil;
    if (![fm createDirectoryAtPath:destRoot withIntermediateDirectories:YES attributes:nil error:&opError]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed,
                                        [NSString stringWithFormat:@"创建用户数据目录失败：%@",
                                                                   opError.localizedDescription ?: @""]);
        }
        return NO;
    }
    // 暂存目录与 UserData 同级，整套解完再改名进位，中途失败不影响本机词库
    NSString *stageRoot = [destRoot stringByAppendingString:@"_stage"];
    [fm removeItemAtPath:stageRoot error:nil];
    if (![fm createDirectoryAtPath:stageRoot withIntermediateDirectories:YES attributes:nil error:&opError]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed,
                                        [NSString stringWithFormat:@"创建自造词暂存目录失败：%@",
                                                                   opError.localizedDescription ?: @""]);
        }
        return NO;
    }

    NSString *prefix = @"user_dict/rime/";
    BOOL ok = YES;
    NSString *failureMessage = nil;
    NSError *failureError = nil;
    for (NSString *unit in order) {
        if (!ok) {
            break;
        }
        NSString *stageUnit = [stageRoot stringByAppendingPathComponent:unit];
        if (![fm createDirectoryAtPath:stageUnit withIntermediateDirectories:YES attributes:nil error:&opError]) {
            ok = NO;
            failureMessage = [NSString stringWithFormat:@"创建自造词目录失败：%@",
                                                        opError.localizedDescription ?: unit];
            break;
        }
        for (YYIBackupZipEntry *entry in entries[unit] ?: @[]) {
            NSString *relative = [entry.name substringFromIndex:prefix.length + unit.length + 1];
            NSString *destPath = [stageUnit stringByAppendingPathComponent:relative];
            NSString *parent = [destPath stringByDeletingLastPathComponent];
            if (![fm createDirectoryAtPath:parent withIntermediateDirectories:YES attributes:nil error:&opError]) {
                ok = NO;
                failureMessage = [NSString stringWithFormat:@"创建自造词子目录失败：%@",
                                                            opError.localizedDescription ?: relative];
                break;
            }
            NSError *entryError = nil;
            NSData *data = [self.reader dataForEntry:entry error:&entryError];
            if (!data) {
                ok = NO;
                failureError = entryError;
                failureMessage = entryError.localizedDescription ?:
                    [NSString stringWithFormat:@"读取自造词条目失败：%@", entry.name];
                break;
            }
            if (![data writeToFile:destPath options:NSDataWritingAtomic error:&opError]) {
                ok = NO;
                failureMessage = [NSString stringWithFormat:@"写入自造词文件失败：%@",
                                                            opError.localizedDescription ?: relative];
                break;
            }
        }
    }

    if (ok && overwrite) {
        NSArray<NSString *> *localUnits = [YYIUserDataBackupManager userDictUnitNamesAtRoot:destRoot];
        for (NSString *local in localUnits) {
            NSString *localPath = [destRoot stringByAppendingPathComponent:local];
            NSError *removeError = nil;
            if (![fm removeItemAtPath:localPath error:&removeError] && [fm fileExistsAtPath:localPath]) {
                ok = NO;
                failureMessage = [NSString stringWithFormat:@"删除本机自造词失败：%@",
                                                            removeError.localizedDescription ?: local];
                break;
            }
        }
    }

    if (ok) {
        for (NSString *unit in order) {
            NSString *stageUnit = [stageRoot stringByAppendingPathComponent:unit];
            NSString *destUnit = [destRoot stringByAppendingPathComponent:unit];
            // 合并模式也整套替换同名方案：LevelDB 的 MANIFEST 与 SST 不能混用两份
            [fm removeItemAtPath:destUnit error:nil];
            NSError *moveError = nil;
            if ([fm moveItemAtPath:stageUnit toPath:destUnit error:&moveError]) {
                continue;
            }
            NSError *copyError = nil;
            if (![fm copyItemAtPath:stageUnit toPath:destUnit error:&copyError]) {
                ok = NO;
                failureMessage = [NSString stringWithFormat:@"写入自造词失败：%@",
                                                            copyError.localizedDescription ?: unit];
                break;
            }
        }
    }

    [fm removeItemAtPath:stageRoot error:nil];
    if (!ok) {
        if (error) {
            *error = failureError ?: YYIBackupMakeError(YYIBackupErrorWriteFailed,
                                                        failureMessage ?: @"导入自造词失败");
        }
        return NO;
    }
    return YES;
}

- (BOOL)importClipboardWithEntries:(NSArray<NSDictionary *> *)entries mode:(YYIImportMode)mode error:(NSError * _Nullable * _Nullable)error {
    if (entries.count == 0) {
        return YES;
    }
    [YYIGroupFileManager migrateLegacyCommonDBIfNeeded];
    YYIDataBase *db = [[YYIDataBase alloc] initWithPath:[YYIGroupFileManager commonDBURL].path];
    if (!db || ![db createPasteboardTableIfNeeded]) {
        if (error) {
            *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"无法打开剪贴板数据库");
        }
        return NO;
    }
    if (mode == YYIImportModeOverwrite) {
        if (![db clearPasteboardHistory]) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"清空剪贴板历史失败");
            }
            return NO;
        }
    }
    for (NSDictionary *entry in entries) {
        NSString *content = entry[@"content"];
        if (![content isKindOfClass:[NSString class]] || content.length == 0) {
            continue;
        }
        NSNumber *timeNumber = entry[@"time"];
        long long milliseconds = [timeNumber isKindOfClass:[NSNumber class]] ? timeNumber.longLongValue : 0;
        NSDate *date = milliseconds > 0 ? [NSDate dateWithTimeIntervalSince1970:milliseconds / 1000.0] : [NSDate date];
        if (![db savePasteboardContent:content createTime:date modifiedTime:date]) {
            if (error) {
                *error = YYIBackupMakeError(YYIBackupErrorWriteFailed, @"写入剪贴板历史失败");
            }
            return NO;
        }
    }
    return YES;
}

@end
