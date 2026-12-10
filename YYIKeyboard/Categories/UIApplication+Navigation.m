//
//  UIApplication+Navigation.m
//  YYIKeyboard
//
//

#import "UIApplication+Navigation.h"
#import <objc/runtime.h>

@implementation UIApplication (Navigation)
+ (BOOL)backToLatestApplication {
    UIApplication *app = UIApplication.sharedApplication;
    Ivar ivarSystemNavigation = class_getInstanceVariable(UIApplication.class, "_systemNavigationAction");
    id action = object_getIvar(app, ivarSystemNavigation);
    if (!action) {
        return NO;
    }

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    [NSObject cancelPreviousPerformRequestsWithTarget:action selector:NSSelectorFromString(@"sendResponseForDestination:") object:0];
    return [action performSelector:NSSelectorFromString(@"sendResponseForDestination:") withObject:0];
#pragma clang diagnostic pop

}

+ (UIViewController *)topMostViewController {
    UIViewController *topController = [self keyWindow].rootViewController;
    while (topController.presentedViewController) {
        topController = topController.presentedViewController;
    }

    return topController;
}

+ (UIWindow *)keyWindow {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateForegroundActive) {
            return windowScene.windows.firstObject;
        }
    }
    return nil;
}
@end

