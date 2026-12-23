//
//  YYIKeyboardLocalStorage.m
//  Keyboard
//
//

#import "YYIKeyboardLocalStorage.h"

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

NSString *const YYIMenuItemEmojicon = @"Emojicon";
NSString *const YYIMenuItemSwitchKeyboard = @"SwitchKeyboard";
NSString *const YYIMenuItemClipBoard = @"ClipBoard";
NSString *const YYIMenuItemPhrases = @"Phrases";
NSString *const YYIMenuItemKeyboardHeight = @"KeyboardHeight";
NSString *const YYIMenuItemOneHanded = @"OneHanded";
NSString *const YYIMenuItemSettings = @"Settings";
NSString *const YYIMenuItemCustom = @"Custom";

@implementation YYIKeyboardLocalStorage

static YYIKeyboardLocalStorage *keyboardLocalStorage;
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
        NSUserDefaults *userDefaults = [NSUserDefaults standardUserDefaults];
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
    return self;
}

- (void)saveGeometry {
    NSUserDefaults *userDefaults = [NSUserDefaults standardUserDefaults];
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
    NSString *raw = [[NSUserDefaults standardUserDefaults] objectForKey:key];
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
    [[NSUserDefaults standardUserDefaults] setObject:[items componentsJoinedByString:@","] forKey:kMenuOrderKey];
}

- (void)saveMenuBar:(NSArray<NSString *> *)items {
    // 空列表存空串，与“从未配置过”（nil，取默认）区分开
    [[NSUserDefaults standardUserDefaults] setObject:[items componentsJoinedByString:@","] forKey:kMenuBarKey];
}

#pragma mark - setter && getter

- (void)setKeyboardType:(NSInteger)keyboardType {
    _keyboardType = keyboardType;
    [[NSUserDefaults standardUserDefaults] setInteger:_keyboardType forKey:kDefaultKeyboardType];
}

- (void)setChineseKeyboardType:(NSInteger)chineseKeyboardType {
    _chineseKeyboardType = chineseKeyboardType;
    [[NSUserDefaults standardUserDefaults] setInteger:_chineseKeyboardType forKey:kChineseKeyboardType];
}

- (void)setOneHandedEnabled:(BOOL)oneHandedEnabled {
    _oneHandedEnabled = oneHandedEnabled;
    [[NSUserDefaults standardUserDefaults] setBool:_oneHandedEnabled forKey:kOneHandedEnabledKey];
}


@end
