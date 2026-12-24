//
//  YYILocalStorageManager.m
//  YYIKeyboard
//
//

#import "YYILocalStorageManager.h"
#import <math.h>
#import "YYICommonHeader.h"
#import "YYIGroupFileManager.h"
#import "YYIDataBase.h"

NSInteger const kYYIMaxHistoryCount = 150;

static NSString *kHasAgreeAgreementVersions = @"kHasAgreeAgreementVersions";
static NSString *kEntryCount = @"kEntryCount";

NSString * const YYISettingKeyChineseJianFanEnable = @"chinese_jian_fan_enable";
NSString * const YYISettingKeyChineseAssociationEnable = @"chinese_association_enable";
NSString * const YYISettingKeyChineseAssociationDateEnable = @"chinese_association_date_enable";
NSString * const YYISettingKeySpaceThinkEnable = @"space_think_enable";
NSString * const YYISettingKeyCnEnInputEnable = @"cn_en_input_enable";
NSString * const YYISettingKeyAutoShiftEnable = @"auto_shift_enable";
NSString * const YYISettingKeyEmojiInputEnable = @"emoji_input_enable";
NSString * const YYISettingKeyDoublePinyinSchemaMode = @"double_pinyin_schema_mode";
NSString * const YYISettingKeyKeyboardMnemonicShowEnable = @"keyboard_mnemonic_show_enable";
NSString * const YYISettingKeySpaceSwipeMoveCursor = @"space_swipe_move_cursor";
NSString * const YYISettingKeySwipeMoveCursorSpeed = @"swipe_move_cursor_speed";
NSString * const YYISettingKeyKeyboardBalloonShowEnable = @"keyboard_balloon_show_enable";
NSString * const YYISettingKeyLongPressTimeout = @"long_press_timeout";
NSString * const YYISettingKeyLx17WithLeftPrefixEnable = @"lx17_with_left_prefix_enable";
NSString * const YYISettingKeyCandidateSize = @"candidate_size";
NSString * const YYISettingKeyKeyPressSoundEnable = @"key_press_sound_enable";
NSString * const YYISettingKeyKeyPressSoundLevel = @"key_press_sound_level";
NSString * const YYISettingKeyKeyPressVibrationEnable = @"key_press_vibration_enable";
NSString * const YYISettingKeyKeyPressVibrationLevel = @"key_press_vibration_level";

static NSArray<NSString *> *YYICandidateSizeStrings(void) {
    return @[@"18", @"21", @"24", @"30", @"40"];
}

@interface YYIGroupUserDefaults : NSUserDefaults
@end

@interface YYILocalStorageManager () {
    YYIGroupUserDefaults *_groupUserDefaults;
}

+ (BOOL)isAppExtension;

@end

@implementation YYIGroupUserDefaults
- (void)setObject:(id)value forKey:(NSString *)defaultName {
    if (![YYILocalStorageManager share].hasFullAccess) {
        return;
    }
    [super setObject:value forKey:defaultName];
}
@end

@implementation YYILocalStorageManager

+ (instancetype)share {
    static YYILocalStorageManager *manager;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[YYILocalStorageManager alloc] init];
    });
    return manager;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _groupUserDefaults = [[YYIGroupUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];

        NSString *filePath = [YYIGroupFileManager commonDBURL].path;

        if (![YYILocalStorageManager isAppExtension]) {
            BOOL hasLaunch = [[NSUserDefaults standardUserDefaults] boolForKey:@"hasLaunch"];
            if (!hasLaunch) {
                [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"hasLaunch"];
            }
            if (!hasLaunch && [[NSFileManager defaultManager] fileExistsAtPath:filePath]) {
                [[NSFileManager defaultManager] removeItemAtURL:[YYIGroupFileManager rootDirURL] error:nil];
                [_groupUserDefaults removePersistentDomainForName:YYI_GROUP_IDENTIFER];
            }
        }

        [self initForAPP];
    }
    return self;
}

- (void)reloadUserDefaults {
    _groupUserDefaults = [[YYIGroupUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];
    [self initForAPP];
}

- (void)initForAPP {
    NSArray *version = [_groupUserDefaults arrayForKey:kHasAgreeAgreementVersions];
    NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
    NSString *appVersion = [infoDictionary objectForKey:@"CFBundleShortVersionString"];

    // 是否同意当前版本的协议
    _shouldShowAgreement = ![version containsObject:appVersion];

    // 词条数
    _entryCount = [_groupUserDefaults integerForKey:kEntryCount];
}

- (void)createDB {
    @autoreleasepool {
        [self openDatabase];
    }
}

/// 每次操作现开现关：键盘扩展挂起时若还握着 SQLite 连接，系统会按 0xdead10cc（挂起时持有文件锁）结束进程
- (YYIDataBase *)openDatabase {
    NSString *path = [YYIGroupFileManager commonDBURL].path;
    if (path.length == 0) {
        return nil;
    }
    YYIDataBase *database = [[YYIDataBase alloc] initWithPath:path];
    [database createPasteboardTableIfNeeded];
    return database;
}

- (void)agreeToTheAgreement {
    _shouldShowAgreement = NO;
    NSArray *versions = [_groupUserDefaults arrayForKey:kHasAgreeAgreementVersions];
    NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
    NSString *appVersion = [infoDictionary objectForKey:@"CFBundleShortVersionString"];
    if (appVersion && ![versions containsObject:appVersion]) {
        [_groupUserDefaults setObject:[@[appVersion] arrayByAddingObjectsFromArray:versions] forKey:kHasAgreeAgreementVersions];
    }
}

+ (BOOL)isAppExtension {
    static BOOL isAppExtension = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = NSClassFromString(@"UIApplication");
        if (!cls || ![cls respondsToSelector:NSSelectorFromString(@"sharedApplication")]) isAppExtension = YES;
        if ([[[NSBundle mainBundle] bundlePath] hasSuffix:@".appex"]) isAppExtension = YES;
    });
    return isAppExtension;
}

#pragma mark - 剪贴板

- (void)savePasteboardContent:(NSString *)content {
    @autoreleasepool {
        NSDate *now = [NSDate date];
        [[self openDatabase] savePasteboardContent:content createTime:now modifiedTime:now];
    }
}

- (NSArray *)queryPasteboardHistory {
    NSArray *result = nil;
    @autoreleasepool {
        result = [[self openDatabase] queryPasteboardHistoryWithLimit:kYYIMaxHistoryCount] ?: @[];
    }
    return result ?: @[];
}

- (BOOL)deletePasteboardHistory:(NSArray *)contents {
    BOOL success = NO;
    @autoreleasepool {
        success = [[self openDatabase] deletePasteboardContents:contents];
    }
    return success;
}

- (BOOL)clearPasteboardHistory {
    BOOL success = NO;
    @autoreleasepool {
        success = [[self openDatabase] clearPasteboardHistory];
    }
    return success;
}

#pragma mark - 设置

- (BOOL)yyi_boolForKey:(NSString *)key defaultValue:(BOOL)defaultValue {
    id value = [_groupUserDefaults objectForKey:key];
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value boolValue];
    }
    return defaultValue;
}

- (YYIKBSettingModel *)inputSetting {
    YYIKBSettingModel *settingModel = [YYIKBSettingModel new];
    settingModel.jianFanChange = [self yyi_boolForKey:YYISettingKeyChineseJianFanEnable defaultValue:NO];
    settingModel.chineseThink = [self yyi_boolForKey:YYISettingKeyChineseAssociationEnable defaultValue:YES];
    settingModel.datePredict = [self yyi_boolForKey:YYISettingKeyChineseAssociationDateEnable defaultValue:YES];
    settingModel.spaceThink = [self yyi_boolForKey:YYISettingKeySpaceThinkEnable defaultValue:NO];
    settingModel.cnEnInput = [self yyi_boolForKey:YYISettingKeyCnEnInputEnable defaultValue:YES];
    settingModel.autoShift = [self yyi_boolForKey:YYISettingKeyAutoShiftEnable defaultValue:NO];
    settingModel.showEmoji = [self yyi_boolForKey:YYISettingKeyEmojiInputEnable defaultValue:YES];

    id schema = [_groupUserDefaults objectForKey:YYISettingKeyDoublePinyinSchemaMode];
    if ([schema isKindOfClass:[NSString class]] &&
        [[YYIKBSettingModel doublePinyinSchemaIdentifiers] containsObject:schema]) {
        settingModel.doublePinyinSchema = schema;
    } else {
        settingModel.doublePinyinSchema = @"flypy";
    }

    settingModel.doublePinyinMnemonic =
        [self yyi_boolForKey:YYISettingKeyKeyboardMnemonicShowEnable defaultValue:NO];
    settingModel.spaceSwipeMoveCursor =
        [self yyi_boolForKey:YYISettingKeySpaceSwipeMoveCursor defaultValue:YES];

    NSInteger speed = [_groupUserDefaults integerForKey:YYISettingKeySwipeMoveCursorSpeed];
    if (speed < 1 || speed > 50) {
        speed = 10;
    }
    settingModel.spaceSwipeMoveCursorSpeed = speed;

    settingModel.keyboardBalloonShow =
        [self yyi_boolForKey:YYISettingKeyKeyboardBalloonShowEnable defaultValue:NO];
    NSInteger longPressTimeout = 400;
    id timeoutValue = [_groupUserDefaults objectForKey:YYISettingKeyLongPressTimeout];
    if ([timeoutValue isKindOfClass:[NSNumber class]]) {
        longPressTimeout = [(NSNumber *)timeoutValue integerValue];
    } else if ([timeoutValue isKindOfClass:[NSString class]]) {
        longPressTimeout = [(NSString *)timeoutValue integerValue];
    }
    if (longPressTimeout < 100 || longPressTimeout > 700) {
        longPressTimeout = 400;
    }
    settingModel.longPressTimeout = longPressTimeout;
    settingModel.lx17WithLeftPrefix =
        [self yyi_boolForKey:YYISettingKeyLx17WithLeftPrefixEnable defaultValue:YES];

    if (!settingModel.chineseThink) {
        settingModel.spaceThink = NO;
    }
    return settingModel;
}

- (void)saveInputSetting:(YYIKBSettingModel *)setting {
    if (!setting) {
        return;
    }
    [_groupUserDefaults setBool:setting.jianFanChange forKey:YYISettingKeyChineseJianFanEnable];
    [_groupUserDefaults setBool:setting.chineseThink forKey:YYISettingKeyChineseAssociationEnable];
    [_groupUserDefaults setBool:setting.datePredict forKey:YYISettingKeyChineseAssociationDateEnable];
    [_groupUserDefaults setBool:(setting.chineseThink ? setting.spaceThink : NO) forKey:YYISettingKeySpaceThinkEnable];
    [_groupUserDefaults setBool:setting.cnEnInput forKey:YYISettingKeyCnEnInputEnable];
    [_groupUserDefaults setBool:setting.autoShift forKey:YYISettingKeyAutoShiftEnable];
    [_groupUserDefaults setBool:setting.showEmoji forKey:YYISettingKeyEmojiInputEnable];
    NSString *schema = setting.doublePinyinSchema;
    if (schema.length == 0 || ![[YYIKBSettingModel doublePinyinSchemaIdentifiers] containsObject:schema]) {
        schema = @"flypy";
    }
    [_groupUserDefaults setObject:schema forKey:YYISettingKeyDoublePinyinSchemaMode];
    [_groupUserDefaults setBool:setting.doublePinyinMnemonic forKey:YYISettingKeyKeyboardMnemonicShowEnable];
    [_groupUserDefaults setBool:setting.spaceSwipeMoveCursor forKey:YYISettingKeySpaceSwipeMoveCursor];
    NSInteger speed = setting.spaceSwipeMoveCursorSpeed;
    if (speed < 1 || speed > 50) {
        speed = 10;
    }
    [_groupUserDefaults setInteger:speed forKey:YYISettingKeySwipeMoveCursorSpeed];
    [_groupUserDefaults setBool:setting.keyboardBalloonShow forKey:YYISettingKeyKeyboardBalloonShowEnable];
    NSInteger longPressTimeout = setting.longPressTimeout;
    if (longPressTimeout < 100 || longPressTimeout > 700) {
        longPressTimeout = 400;
    }
    [_groupUserDefaults setInteger:longPressTimeout forKey:YYISettingKeyLongPressTimeout];
    [_groupUserDefaults setBool:setting.lx17WithLeftPrefix forKey:YYISettingKeyLx17WithLeftPrefixEnable];
}

- (float)candidateFontSize {
    id raw = [_groupUserDefaults objectForKey:YYISettingKeyCandidateSize];
    NSString *text = nil;
    if ([raw isKindOfClass:[NSString class]]) {
        text = [(NSString *)raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    } else if ([raw isKindOfClass:[NSNumber class]]) {
        text = [NSString stringWithFormat:@"%ld", (long)[(NSNumber *)raw integerValue]];
    }
    if (text.length > 0 && [YYICandidateSizeStrings() containsObject:text]) {
        return [text floatValue];
    }
    return 24;
}

- (void)setCandidateFontSize:(float)candidateFontSize {
    NSArray<NSString *> *sizes = YYICandidateSizeStrings();
    NSString *matched = nil;
    for (NSString *size in sizes) {
        if (fabsf([size floatValue] - candidateFontSize) < 0.01f) {
            matched = size;
            break;
        }
    }
    if (!matched) {
        matched = sizes.firstObject;
        float bestDiff = fabsf([matched floatValue] - candidateFontSize);
        for (NSString *size in sizes) {
            float diff = fabsf([size floatValue] - candidateFontSize);
            if (diff < bestDiff) {
                bestDiff = diff;
                matched = size;
            }
        }
    }
    [_groupUserDefaults setObject:matched forKey:YYISettingKeyCandidateSize];
}

- (BOOL)keyPressSoundEnable {
    return [self yyi_boolForKey:YYISettingKeyKeyPressSoundEnable defaultValue:YES];
}

- (void)setKeyPressSoundEnable:(BOOL)keyPressSoundEnable {
    [_groupUserDefaults setBool:keyPressSoundEnable forKey:YYISettingKeyKeyPressSoundEnable];
}

- (NSInteger)keyPressSoundLevel {
    id raw = [_groupUserDefaults objectForKey:YYISettingKeyKeyPressSoundLevel];
    NSInteger value = 50;
    if ([raw isKindOfClass:[NSNumber class]]) {
        value = [(NSNumber *)raw integerValue];
    } else if ([raw isKindOfClass:[NSString class]]) {
        NSInteger parsed = [(NSString *)raw integerValue];
        if ([(NSString *)raw length] > 0) {
            value = parsed;
        }
    }
    return MIN(MAX(value, 0), 100);
}

- (void)setKeyPressSoundLevel:(NSInteger)keyPressSoundLevel {
    NSInteger value = MIN(MAX(keyPressSoundLevel, 0), 100);
    [_groupUserDefaults setInteger:value forKey:YYISettingKeyKeyPressSoundLevel];
}

- (BOOL)keyPressVibrationEnable {
    return [self yyi_boolForKey:YYISettingKeyKeyPressVibrationEnable defaultValue:YES];
}

- (void)setKeyPressVibrationEnable:(BOOL)keyPressVibrationEnable {
    [_groupUserDefaults setBool:keyPressVibrationEnable forKey:YYISettingKeyKeyPressVibrationEnable];
}

- (NSInteger)keyPressVibrationLevel {
    id raw = [_groupUserDefaults objectForKey:YYISettingKeyKeyPressVibrationLevel];
    NSInteger value = 1;
    if ([raw isKindOfClass:[NSNumber class]]) {
        value = [(NSNumber *)raw integerValue];
    } else if ([raw isKindOfClass:[NSString class]] && [(NSString *)raw length] > 0) {
        value = [(NSString *)raw integerValue];
    }
    return MIN(MAX(value, 1), 6);
}

- (void)setKeyPressVibrationLevel:(NSInteger)keyPressVibrationLevel {
    NSInteger value = MIN(MAX(keyPressVibrationLevel, 1), 6);
    [_groupUserDefaults setInteger:value forKey:YYISettingKeyKeyPressVibrationLevel];
}

- (BOOL)hasFullAccess {
    return ![YYILocalStorageManager isAppExtension] || _hasFullAccess;
}

@end
