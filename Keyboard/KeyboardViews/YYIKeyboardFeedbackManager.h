//
//  YYIKeyboardFeedbackManager.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface YYIKeyboardFeedbackManager : NSObject
+ (instancetype)share;
@property (nonatomic, assign) BOOL enable;
- (void)play;
@end

NS_ASSUME_NONNULL_END
