//
//  UIScrollView+YYIScrollEdgeEffect.m
//  Keyboard
//

#import "UIScrollView+YYIScrollEdgeEffect.h"

@implementation UIScrollView (YYIScrollEdgeEffect)

- (void)yyi_disableScrollEdgeEffect {
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
    if (@available(iOS 26.0, *)) {
        self.topEdgeEffect.hidden = YES;
        self.bottomEdgeEffect.hidden = YES;
        self.leftEdgeEffect.hidden = YES;
        self.rightEdgeEffect.hidden = YES;
    }
#endif
}

@end

@implementation UIView (YYIScrollEdgeEffect)

- (void)yyi_disableScrollEdgeEffectsRecursively {
    if ([self isKindOfClass:[UIScrollView class]]) {
        [(UIScrollView *)self yyi_disableScrollEdgeEffect];
    }
    for (UIView *subview in self.subviews) {
        [subview yyi_disableScrollEdgeEffectsRecursively];
    }
}

@end
