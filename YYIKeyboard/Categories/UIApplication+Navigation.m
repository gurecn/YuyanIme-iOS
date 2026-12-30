//
//  UIApplication+Navigation.m
//  YYIKeyboard
//
//

#import "UIApplication+Navigation.h"

@implementation UIApplication (Navigation)
+ (UIViewController *)topMostViewController {
    UIViewController *topController = [self keyWindow].rootViewController;
    while (topController.presentedViewController) {
        topController = topController.presentedViewController;
    }

    return topController;
}

+ (UIWindow *)keyWindow {
    UIWindow *fallback = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateForegroundActive) {
            return windowScene.windows.firstObject;
        }
        // 进入后台 / 冷启动激活前也保留一个可用窗口（用于 endEditing 等）
        if (!fallback) {
            fallback = windowScene.windows.firstObject;
        }
    }
    return fallback;
}
@end

