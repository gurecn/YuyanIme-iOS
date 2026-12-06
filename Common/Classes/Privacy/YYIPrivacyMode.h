//
//  YYIPrivacyMode.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 与 Android 三端对齐的隐私档位：
/// normal 完整功能；privacy 停止自造词/词频并清 userdb；incognito 再加剪切板与常用语清理
typedef NS_ENUM(NSInteger, YYIPrivacyMode) {
    YYIPrivacyModeNormal = 0,
    YYIPrivacyModePrivacy,
    YYIPrivacyModeIncognito,
};

NS_ASSUME_NONNULL_END
