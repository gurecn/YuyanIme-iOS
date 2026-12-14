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
static const CGFloat kDefaultKeyboardAreaHeight = 215;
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
    }
    return self;
}

- (void)saveGeometry {
    NSUserDefaults *userDefaults = [NSUserDefaults standardUserDefaults];
    [userDefaults setDouble:_keyboardHeight forKey:kKeyboardHeightKey];
    [userDefaults setDouble:_keyboardWidthRatio forKey:kKeyboardWidthRatioKey];
    [userDefaults setDouble:_keyboardOffsetXRatio forKey:kKeyboardOffsetXRatioKey];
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


@end
