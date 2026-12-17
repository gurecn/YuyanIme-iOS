//
//  YYIKeyboardFeedbackManager.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, YYIKeySoundEffect) {
    YYIKeySoundEffectStandard = 0,
    YYIKeySoundEffectSpace,
    YYIKeySoundEffectDelete,
    YYIKeySoundEffectReturn,
};

@interface YYIKeyboardFeedbackManager : NSObject
+ (instancetype)share;
@property (nonatomic, assign) BOOL enable;
- (void)play;
- (void)playEffect:(YYIKeySoundEffect)effect;
- (void)vibrate;
@end

NS_ASSUME_NONNULL_END
