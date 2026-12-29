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
NSString * const YYISettingKeyChineseExtendedCharsetEnable = @"chinese_extended_charset_enable";
NSString * const YYISettingKeyChineseAssociationEnable = @"chinese_association_enable";
NSString * const YYISettingKeyChineseAssociationDateEnable = @"chinese_association_date_enable";
NSString * const YYISettingKeySpaceThinkEnable = @"space_think_enable";
NSString * const YYISettingKeyCnEnInputEnable = @"cn_en_input_enable";
NSString * const YYISettingKeySearchEnglishCellEnable = @"search_english_cell_enable";
NSString * const YYISettingKeyAbcSpaceAutoEnable = @"abc_space_auto_enable";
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

static NSString *kSettingsPrefsMigratedToGroupKey = @"kSettingsPrefsMigratedToGroup";

/// 设置项全部键；迁移时只补 App Group 中缺失的键
static NSArray<NSString *> *YYIAllSettingKeys(void) {
    return @[
        YYISettingKeyChineseJianFanEnable,
        YYISettingKeyChineseExtendedCharsetEnable,
        YYISettingKeyChineseAssociationEnable,
        YYISettingKeyChineseAssociationDateEnable,
        YYISettingKeySpaceThinkEnable,
        YYISettingKeyCnEnInputEnable,
        YYISettingKeySearchEnglishCellEnable,
        YYISettingKeyAbcSpaceAutoEnable,
        YYISettingKeyEmojiInputEnable,
        YYISettingKeyDoublePinyinSchemaMode,
        YYISettingKeyKeyboardMnemonicShowEnable,
        YYISettingKeySpaceSwipeMoveCursor,
        YYISettingKeySwipeMoveCursorSpeed,
        YYISettingKeyKeyboardBalloonShowEnable,
        YYISettingKeyLongPressTimeout,
        YYISettingKeyLx17WithLeftPrefixEnable,
        YYISettingKeyCandidateSize,
        YYISettingKeyKeyPressSoundEnable,
        YYISettingKeyKeyPressSoundLevel,
        YYISettingKeyKeyPressVibrationEnable,
        YYISettingKeyKeyPressVibrationLevel,
    ];
}

@interface YYILocalStorageManager () {
    NSUserDefaults *_groupUserDefaults;
    NSUserDefaults *_activeDefaults;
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
        _groupUserDefaults = [[NSUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];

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

        [self migrateLocalSettingsToGroupIfNeeded];
        _activeDefaults = [self activeDefaults];
        [self initForAPP];
    }
    return self;
}

- (void)reloadUserDefaults {
    // 宿主与键盘扩展是两个进程：写入方落盘后重建实例，避免读到本进程缓存的旧值
    [_groupUserDefaults synchronize];
    _groupUserDefaults = [[NSUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];
    [_groupUserDefaults synchronize];
    [self migrateLocalSettingsToGroupIfNeeded];
    _activeDefaults = [self activeDefaults];
    [self initForAPP];
}

- (NSUserDefaults *)activeDefaults {
    // 未开启「允许完全访问」的键盘扩展读不到 App Group，退回扩展本地 defaults，设置写入不再静默丢弃
    if (self.hasFullAccess) {
        return _groupUserDefaults;
    }
    return [NSUserDefaults standardUserDefaults];
}

/// 扩展在开启完全访问后一次性把旧扩展本地设置补进 App Group，旧副本保留以便降级
- (void)migrateLocalSettingsToGroupIfNeeded {
    if (![YYILocalStorageManager isAppExtension] || !self.hasFullAccess) {
        return;
    }
    NSUserDefaults *group = _groupUserDefaults;
    if ([group boolForKey:kSettingsPrefsMigratedToGroupKey]) {
        return;
    }
    NSUserDefaults *local = [NSUserDefaults standardUserDefaults];
    for (NSString *key in YYIAllSettingKeys()) {
        id value = [local objectForKey:key];
        if (value != nil && [group objectForKey:key] == nil) {
            [group setObject:value forKey:key];
        }
    }
    [group setBool:YES forKey:kSettingsPrefsMigratedToGroupKey];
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
    // 未授权时既不打开也不建库，剪贴板历史读写一律不发生
    if (!self.hasFullAccess) {
        return nil;
    }
    [YYIGroupFileManager migrateLegacyCommonDBIfNeeded];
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
    if (!self.hasFullAccess) {
        return;
    }
    @autoreleasepool {
        NSDate *now = [NSDate date];
        [[self openDatabase] savePasteboardContent:content createTime:now modifiedTime:now];
    }
}

- (NSArray *)queryPasteboardHistory {
    if (!self.hasFullAccess) {
        return @[];
    }
    NSArray *result = nil;
    @autoreleasepool {
        result = [[self openDatabase] queryPasteboardHistoryWithLimit:kYYIMaxHistoryCount] ?: @[];
    }
    return result ?: @[];
}

- (BOOL)deletePasteboardHistory:(NSArray *)contents {
    if (!self.hasFullAccess) {
        return NO;
    }
    BOOL success = NO;
    @autoreleasepool {
        success = [[self openDatabase] deletePasteboardContents:contents];
    }
    return success;
}

- (BOOL)clearPasteboardHistory {
    if (!self.hasFullAccess) {
        return NO;
    }
    BOOL success = NO;
    @autoreleasepool {
        success = [[self openDatabase] clearPasteboardHistory];
    }
    return success;
}

#pragma mark - 设置

- (BOOL)yyi_boolForKey:(NSString *)key defaultValue:(BOOL)defaultValue {
    id value = [_activeDefaults objectForKey:key];
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value boolValue];
    }
    return defaultValue;
}

- (YYIKBSettingModel *)inputSetting {
    YYIKBSettingModel *settingModel = [YYIKBSettingModel new];
    settingModel.jianFanChange = [self yyi_boolForKey:YYISettingKeyChineseJianFanEnable defaultValue:NO];
    settingModel.extendedCharset = [self yyi_boolForKey:YYISettingKeyChineseExtendedCharsetEnable defaultValue:NO];
    settingModel.chineseThink = [self yyi_boolForKey:YYISettingKeyChineseAssociationEnable defaultValue:YES];
    settingModel.datePredict = [self yyi_boolForKey:YYISettingKeyChineseAssociationDateEnable defaultValue:YES];
    settingModel.spaceThink = [self yyi_boolForKey:YYISettingKeySpaceThinkEnable defaultValue:NO];
    settingModel.cnEnInput = [self yyi_boolForKey:YYISettingKeyCnEnInputEnable defaultValue:YES];
    settingModel.searchEnglishCell = [self searchEnglishCellEnabled];
    settingModel.abcSpaceAuto = [self yyi_boolForKey:YYISettingKeyAbcSpaceAutoEnable defaultValue:NO];
    settingModel.showEmoji = [self yyi_boolForKey:YYISettingKeyEmojiInputEnable defaultValue:YES];

    id schema = [_activeDefaults objectForKey:YYISettingKeyDoublePinyinSchemaMode];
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

    NSInteger speed = [_activeDefaults integerForKey:YYISettingKeySwipeMoveCursorSpeed];
    if (speed < 1 || speed > 50) {
        speed = 10;
    }
    settingModel.spaceSwipeMoveCursorSpeed = speed;

    settingModel.keyboardBalloonShow =
        [self yyi_boolForKey:YYISettingKeyKeyboardBalloonShowEnable defaultValue:NO];
    NSInteger longPressTimeout = 400;
    id timeoutValue = [_activeDefaults objectForKey:YYISettingKeyLongPressTimeout];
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

- (BOOL)searchEnglishCellEnabled {
    return [self yyi_boolForKey:YYISettingKeySearchEnglishCellEnable defaultValue:YES];
}

- (void)setSearchEnglishCellEnabled:(BOOL)enabled {
    [_activeDefaults setBool:enabled forKey:YYISettingKeySearchEnglishCellEnable];
    // 扩展可能在切换后立刻被挂起，落盘保证主 App 返回前台时能读到
    [_activeDefaults synchronize];
}

- (void)saveInputSetting:(YYIKBSettingModel *)setting {
    if (!setting) {
        return;
    }
    NSUserDefaults *defaults = _activeDefaults;
    [defaults setBool:setting.jianFanChange forKey:YYISettingKeyChineseJianFanEnable];
    [defaults setBool:setting.extendedCharset forKey:YYISettingKeyChineseExtendedCharsetEnable];
    [defaults setBool:setting.chineseThink forKey:YYISettingKeyChineseAssociationEnable];
    [defaults setBool:setting.datePredict forKey:YYISettingKeyChineseAssociationDateEnable];
    [defaults setBool:(setting.chineseThink ? setting.spaceThink : NO) forKey:YYISettingKeySpaceThinkEnable];
    [defaults setBool:setting.cnEnInput forKey:YYISettingKeyCnEnInputEnable];
    [defaults setBool:setting.searchEnglishCell forKey:YYISettingKeySearchEnglishCellEnable];
    [defaults setBool:setting.abcSpaceAuto forKey:YYISettingKeyAbcSpaceAutoEnable];
    [defaults setBool:setting.showEmoji forKey:YYISettingKeyEmojiInputEnable];
    NSString *schema = setting.doublePinyinSchema;
    if (schema.length == 0 || ![[YYIKBSettingModel doublePinyinSchemaIdentifiers] containsObject:schema]) {
        schema = @"flypy";
    }
    [defaults setObject:schema forKey:YYISettingKeyDoublePinyinSchemaMode];
    [defaults setBool:setting.doublePinyinMnemonic forKey:YYISettingKeyKeyboardMnemonicShowEnable];
    [defaults setBool:setting.spaceSwipeMoveCursor forKey:YYISettingKeySpaceSwipeMoveCursor];
    NSInteger speed = setting.spaceSwipeMoveCursorSpeed;
    if (speed < 1 || speed > 50) {
        speed = 10;
    }
    [defaults setInteger:speed forKey:YYISettingKeySwipeMoveCursorSpeed];
    [defaults setBool:setting.keyboardBalloonShow forKey:YYISettingKeyKeyboardBalloonShowEnable];
    NSInteger longPressTimeout = setting.longPressTimeout;
    if (longPressTimeout < 100 || longPressTimeout > 700) {
        longPressTimeout = 400;
    }
    [defaults setInteger:longPressTimeout forKey:YYISettingKeyLongPressTimeout];
    [defaults setBool:setting.lx17WithLeftPrefix forKey:YYISettingKeyLx17WithLeftPrefixEnable];
    [defaults synchronize];
}

- (float)candidateFontSize {
    id raw = [_activeDefaults objectForKey:YYISettingKeyCandidateSize];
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
    [_activeDefaults setObject:matched forKey:YYISettingKeyCandidateSize];
}

- (BOOL)keyPressSoundEnable {
    return [self yyi_boolForKey:YYISettingKeyKeyPressSoundEnable defaultValue:YES];
}

- (void)setKeyPressSoundEnable:(BOOL)keyPressSoundEnable {
    [_activeDefaults setBool:keyPressSoundEnable forKey:YYISettingKeyKeyPressSoundEnable];
}

- (NSInteger)keyPressSoundLevel {
    id raw = [_activeDefaults objectForKey:YYISettingKeyKeyPressSoundLevel];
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
    [_activeDefaults setInteger:value forKey:YYISettingKeyKeyPressSoundLevel];
}

- (BOOL)keyPressVibrationEnable {
    return [self yyi_boolForKey:YYISettingKeyKeyPressVibrationEnable defaultValue:YES];
}

- (void)setKeyPressVibrationEnable:(BOOL)keyPressVibrationEnable {
    [_activeDefaults setBool:keyPressVibrationEnable forKey:YYISettingKeyKeyPressVibrationEnable];
}

- (NSInteger)keyPressVibrationLevel {
    id raw = [_activeDefaults objectForKey:YYISettingKeyKeyPressVibrationLevel];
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
    [_activeDefaults setInteger:value forKey:YYISettingKeyKeyPressVibrationLevel];
}

- (BOOL)hasFullAccess {
    return ![YYILocalStorageManager isAppExtension] || _hasFullAccess;
}

@end
