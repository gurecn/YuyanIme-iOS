//
//  YYIPrivacyManager.h
//  Common
//

#import <Foundation/Foundation.h>
#import "YYIPrivacyMode.h"

NS_ASSUME_NONNULL_BEGIN

@interface YYIPrivacyManager : NSObject

+ (YYIPrivacyMode)mode;
+ (BOOL)isPrivacyEnabled;
+ (BOOL)isIncognito;

+ (NSString *)titleForMode:(YYIPrivacyMode)mode;
+ (NSString *)detailForMode:(YYIPrivacyMode)mode;

+ (void)applyMode:(YYIPrivacyMode)mode;

#pragma mark - 清理令牌

+ (double)pendingCleanupToken;
+ (double)appliedCleanupToken;
+ (BOOL)hasPendingCleanup;
+ (void)markCleanupApplied:(double)token;

#pragma mark - 键盘扩展专用

+ (void)removeUserDictionaryFiles;

@end

NS_ASSUME_NONNULL_END
