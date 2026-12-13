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
    }
    return self;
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
