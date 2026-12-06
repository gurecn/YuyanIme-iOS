//
//  UIPasteboard+Search.m
//  YYIKeyboard
//
//

#import "UIPasteboard+Search.h"

@implementation UIPasteboard (Search)

NSInteger lastChangeCount;

- (void)checkPasteboardHasStrings:(void (^)(BOOL result))block {
    if (@available(iOS 14.0,*)) {
        NSSet *patterns = [[NSSet alloc] initWithObjects:UIPasteboardDetectionPatternProbableWebURL, UIPasteboardDetectionPatternNumber, UIPasteboardDetectionPatternProbableWebSearch, nil];
        [self detectPatternsForPatterns:patterns completionHandler:^(NSSet<UIPasteboardDetectionPattern> * _Nullable result, NSError * _Nullable error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                block(result && result.count && self.changeCount != lastChangeCount);
                lastChangeCount = self.changeCount;
            });
        }];
    } else {
        block(self.hasStrings);
    }
}

@end
