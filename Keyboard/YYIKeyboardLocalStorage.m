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
