//
//  YYIKeyboardLocalStorage.m
//  Keyboard
//
//
//

#import "YYIKeyboardLocalStorage.h"
#import "YYICommonHeader.h"
#import "YYILocalStorageManager.h"

static YYIKeyboardLocalStorage *keyboardLocalStorage;
static NSString *kHasUseVoiceRecord = @"kHasUseVoiceRecord";
static NSString *kDefaultKeyboardType = @"kDefaultKeyboardType";
static NSString *kChineseKeyboardType = @"kChineseKeyboardType";
static NSString *kKeyboardHeightKey = @"kKeyboardHeightKey";
static NSString *kKeyboardWidthRatioKey = @"kKeyboardWidthRatioKey";
static NSString *kKeyboardOffsetXRatioKey = @"kKeyboardOffsetXRatioKey";
static NSString *kOneHandedEnabledKey = @"kOneHandedEnabledKey";
static NSString *kOneHandedKeyboardHeightKey = @"kOneHandedKeyboardHeightKey";
static NSString *kOneHandedWidthRatioKey = @"kOneHandedWidthRatioKey";
static NSString *kOneHandedOffsetXRatioKey = @"kOneHandedOffsetXRatioKey";
static const CGFloat kDefaultKeyboardAreaHeight = 215;
static const CGFloat kDefaultOneHandedWidthRatio = 0.8;
static const CGFloat kDefaultOneHandedOffsetXRatio = 1;
static NSString *kHasFinishedContactsGuide = @"kHasFinishedContactsGuide";
static NSString *kHasFinishedTextEncryptGuide = @"kHasFinishedTextEncryptGuide";

static NSString *kIsFilterIndexKey = @"kIsFilterIndexKey";
static NSString *kMenuOrderKey = @"kKeyboardMenuOrderKey";
static NSString *kMenuBarKey = @"kKeyboardMenuBarKey";
static NSString *kKeyboardPrefsMigratedToGroupKey = @"kKeyboardPrefsMigratedToGroup";

NSString *const YYIMenuItemEmojicon = @"Emojicon";
NSString *const YYIMenuItemSwitchKeyboard = @"SwitchKeyboard";
NSString *const YYIMenuItemClipBoard = @"ClipBoard";
NSString *const YYIMenuItemPhrases = @"Phrases";
NSString *const YYIMenuItemKeyboardHeight = @"KeyboardHeight";
NSString *const YYIMenuItemOneHanded = @"OneHanded";
NSString *const YYIMenuItemSettings = @"Settings";
NSString *const YYIMenuItemCustom = @"Custom";

@interface YYIKeyboardLocalStorage () {
    NSUserDefaults *_defaults;
    NSUserDefaults *_groupDefaults;
}
@end

@implementation YYIKeyboardLocalStorage

+ (instancetype)share {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        keyboardLocalStorage = [YYIKeyboardLocalStorage new];
    });
    return keyboardLocalStorage;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [self reloadFromDefaults];
    }
    return self;
}

/// 键盘偏好全部键；迁移时只补 App Group 中缺失的键
+ (NSArray<NSString *> *)allPreferenceKeys {
    return @[
        kDefaultKeyboardType,
        kChineseKeyboardType,
        kKeyboardHeightKey,
        kKeyboardWidthRatioKey,
        kKeyboardOffsetXRatioKey,
        kOneHandedEnabledKey,
        kOneHandedKeyboardHeightKey,
        kOneHandedWidthRatioKey,
        kOneHandedOffsetXRatioKey,
        kMenuOrderKey,
        kMenuBarKey,
    ];
}

- (NSUserDefaults *)groupDefaults {
    if (!_groupDefaults) {
        _groupDefaults = [[NSUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];
    }
    return _groupDefaults;
}

- (NSUserDefaults *)activeDefaults {
    // 未开启「允许完全访问」的键盘扩展读不到 App Group，退回扩展本地 defaults，保证打字与本地偏好仍可用
    if ([YYILocalStorageManager share].hasFullAccess) {
        return [self groupDefaults];
    }
    return [NSUserDefaults standardUserDefaults];
}

/// 扩展在开启完全访问后一次性把旧扩展本地偏好补进 App Group，旧副本保留以便降级
- (void)migrateLocalDefaultsToGroupIfNeeded {
    if (![YYILocalStorageManager isAppExtension] || ![YYILocalStorageManager share].hasFullAccess) {
        return;
    }
    NSUserDefaults *group = [self groupDefaults];
    if ([group boolForKey:kKeyboardPrefsMigratedToGroupKey]) {
        return;
    }
    NSUserDefaults *local = [NSUserDefaults standardUserDefaults];
    for (NSString *key in [YYIKeyboardLocalStorage allPreferenceKeys]) {
        id value = [local objectForKey:key];
        if (value != nil && [group objectForKey:key] == nil) {
            [group setObject:value forKey:key];
        }
    }
    [group setBool:YES forKey:kKeyboardPrefsMigratedToGroupKey];
}

- (void)reloadFromDefaults {
    if ([YYILocalStorageManager share].hasFullAccess) {
        _groupDefaults = [[NSUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];
        [self migrateLocalDefaultsToGroupIfNeeded];
    }
    _defaults = [self activeDefaults];
    NSUserDefaults *userDefaults = _defaults;
    _keyboardType = [userDefaults integerForKey:kDefaultKeyboardType];
    _chineseKeyboardType = [userDefaults integerForKey:kChineseKeyboardType];
    _keyboardHeight = [userDefaults doubleForKey:kKeyboardHeightKey];
    if (_keyboardHeight <= 0) {
        _keyboardHeight = kDefaultKeyboardAreaHeight;
    }
    _keyboardWidthRatio = [userDefaults doubleForKey:kKeyboardWidthRatioKey];
    if (_keyboardWidthRatio <= 0) {
        _keyboardWidthRatio = 1;
    }
    _keyboardOffsetXRatio = [userDefaults doubleForKey:kKeyboardOffsetXRatioKey];
    _oneHandedEnabled = [userDefaults boolForKey:kOneHandedEnabledKey];
    _oneHandedKeyboardHeight = [userDefaults doubleForKey:kOneHandedKeyboardHeightKey];
    if (_oneHandedKeyboardHeight <= 0) {
        _oneHandedKeyboardHeight = kDefaultKeyboardAreaHeight;
    }
    _oneHandedWidthRatio = [userDefaults doubleForKey:kOneHandedWidthRatioKey];
    if (_oneHandedWidthRatio <= 0) {
        _oneHandedWidthRatio = kDefaultOneHandedWidthRatio;
    }
    _oneHandedOffsetXRatio = [userDefaults objectForKey:kOneHandedOffsetXRatioKey] ? [userDefaults doubleForKey:kOneHandedOffsetXRatioKey] : kDefaultOneHandedOffsetXRatio;
}

- (void)saveGeometry {
    NSUserDefaults *userDefaults = _defaults ?: [self activeDefaults];
    [userDefaults setDouble:_keyboardHeight forKey:kKeyboardHeightKey];
    [userDefaults setDouble:_keyboardWidthRatio forKey:kKeyboardWidthRatioKey];
    [userDefaults setDouble:_keyboardOffsetXRatio forKey:kKeyboardOffsetXRatioKey];
    [userDefaults setBool:_oneHandedEnabled forKey:kOneHandedEnabledKey];
    [userDefaults setDouble:_oneHandedKeyboardHeight forKey:kOneHandedKeyboardHeightKey];
    [userDefaults setDouble:_oneHandedWidthRatio forKey:kOneHandedWidthRatioKey];
    [userDefaults setDouble:_oneHandedOffsetXRatio forKey:kOneHandedOffsetXRatioKey];
}

#pragma mark - 菜单定制

+ (NSArray<NSString *> *)allMenuItemIDs {
    return @[
        YYIMenuItemEmojicon,
        YYIMenuItemSwitchKeyboard,
        YYIMenuItemClipBoard,
        YYIMenuItemPhrases,
        YYIMenuItemKeyboardHeight,
        YYIMenuItemOneHanded,
        YYIMenuItemCustom,
        YYIMenuItemSettings,
    ];
}

+ (NSArray<NSString *> *)defaultMenuOrder {
    return [self allMenuItemIDs];
}

+ (NSArray<NSString *> *)defaultMenuBar {
    return @[YYIMenuItemEmojicon];
}

- (NSArray<NSString *> *)sanitizedMenuItemsForKey:(NSString *)key allowEmpty:(BOOL)allowEmpty {
    NSUserDefaults *userDefaults = _defaults ?: [self activeDefaults];
    NSString *raw = [userDefaults objectForKey:key];
    if (raw == nil) {
        return allowEmpty ? @[] : [YYIKeyboardLocalStorage defaultMenuOrder];
    }
    NSArray<NSString *> *all = [YYIKeyboardLocalStorage allMenuItemIDs];
    NSMutableArray<NSString *> *result = [NSMutableArray array];
    for (NSString *item in [raw componentsSeparatedByString:@","]) {
        if ([all containsObject:item] && ![result containsObject:item]) {
            [result addObject:item];
        }
    }
    // 设置面板必须包含全部菜单项，缺失的补在末尾；工具栏允许为空
    if (!allowEmpty) {
        for (NSString *item in all) {
            if (![result containsObject:item]) {
                [result addObject:item];
            }
        }
    }
    return [result copy];
}

- (NSArray<NSString *> *)menuOrderItems {
    return [self sanitizedMenuItemsForKey:kMenuOrderKey allowEmpty:NO];
}

- (NSArray<NSString *> *)menuBarItems {
    return [self sanitizedMenuItemsForKey:kMenuBarKey allowEmpty:YES];
}

- (void)saveMenuOrder:(NSArray<NSString *> *)items {
    NSUserDefaults *userDefaults = _defaults ?: [self activeDefaults];
    [userDefaults setObject:[items componentsJoinedByString:@","] forKey:kMenuOrderKey];
}

- (void)saveMenuBar:(NSArray<NSString *> *)items {
    // 空列表存空串，与“从未配置过”（nil，取默认）区分开
    NSUserDefaults *userDefaults = _defaults ?: [self activeDefaults];
    [userDefaults setObject:[items componentsJoinedByString:@","] forKey:kMenuBarKey];
}

#pragma mark - setter && getter

- (void)setKeyboardType:(NSInteger)keyboardType {
    _keyboardType = keyboardType;
    NSUserDefaults *userDefaults = _defaults ?: [self activeDefaults];
    [userDefaults setInteger:_keyboardType forKey:kDefaultKeyboardType];
}

- (void)setChineseKeyboardType:(NSInteger)chineseKeyboardType {
    _chineseKeyboardType = chineseKeyboardType;
    NSUserDefaults *userDefaults = _defaults ?: [self activeDefaults];
    [userDefaults setInteger:_chineseKeyboardType forKey:kChineseKeyboardType];
}

- (void)setOneHandedEnabled:(BOOL)oneHandedEnabled {
    _oneHandedEnabled = oneHandedEnabled;
    NSUserDefaults *userDefaults = _defaults ?: [self activeDefaults];
    [userDefaults setBool:_oneHandedEnabled forKey:kOneHandedEnabledKey];
}


@end
