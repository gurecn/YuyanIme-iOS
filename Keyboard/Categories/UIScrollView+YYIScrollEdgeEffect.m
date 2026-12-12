//
//  UIScrollView+YYIScrollEdgeEffect.m
//  Keyboard
//

#import "UIScrollView+YYIScrollEdgeEffect.h"

@implementation UIScrollView (YYIScrollEdgeEffect)

- (void)yyi_disableTopScrollEdgeEffect {
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
    if (@available(iOS 26.0, *)) {
        self.topEdgeEffect.hidden = YES;
    }
#endif
}

@end

@implementation UIView (YYIScrollEdgeEffect)

- (void)yyi_disableTopScrollEdgeEffectsRecursively {
    if ([self isKindOfClass:[UIScrollView class]]) {
        [(UIScrollView *)self yyi_disableTopScrollEdgeEffect];
    }
    for (UIView *subview in self.subviews) {
        [subview yyi_disableTopScrollEdgeEffectsRecursively];
    }
}

@end
