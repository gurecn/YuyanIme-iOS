//
//  UIPasteboard+Search.h
//  YYIKeyboard
//
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIPasteboard (Search)
- (void)checkPasteboardHasStrings:(void (^)(BOOL result))block;
@end

NS_ASSUME_NONNULL_END
