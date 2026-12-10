//
//  SceneDelegate.m
//  YYIKeyboard
//
//

#import "SceneDelegate.h"
#import "AppDelegate.h"
#import "AppDelegate+SchemeHandler.h"
#import "YYIAgreementVC.h"
#import "YYIKeyboardGuideVC.h"
#import "YYILocalStorageManager.h"
#import "YYINavViewController.h"
#import "YYISettingVC.h"

static UIViewController *YYIMakeRootViewController(void) {
    return [[YYINavViewController alloc] initWithRootViewController:[YYISettingVC new]];
}

@interface SceneDelegate ()
@property (nonatomic, strong) NSMutableArray<NSURL *> *pendingURLs;
@end

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }

    UIWindow *window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window = window;

    if ([YYILocalStorageManager share].shouldShowAgreement) {
        YYIAgreementVC *vc = [[YYIAgreementVC alloc] init];
        __weak typeof(window) wWindow = window;
        vc.complete = ^{
            wWindow.rootViewController = YYIMakeRootViewController();
            [[YYILocalStorageManager share] agreeToTheAgreement];
        };
        window.rootViewController = vc;
    } else {
        window.rootViewController = YYIMakeRootViewController();
    }
    [window makeKeyAndVisible];

    // 此时场景尚未激活，URL 延迟到 sceneDidBecomeActive 再处理
    for (UIOpenURLContext *context in connectionOptions.URLContexts) {
        [self.pendingURLs addObject:context.URL];
    }
}

- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)URLContexts {
    for (UIOpenURLContext *context in URLContexts) {
        if (scene.activationState == UISceneActivationStateForegroundActive) {
            [self handleURL:context.URL];
        } else {
            [self.pendingURLs addObject:context.URL];
        }
    }
}

- (void)sceneDidBecomeActive:(UIScene *)scene {
    for (NSURL *url in self.pendingURLs) {
        [self handleURL:url];
    }
    [self.pendingURLs removeAllObjects];

    AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
    [appDelegate yyi_applicationDidEnterForeground:UIApplication.sharedApplication];
    [YYIKeyboardGuideVC showGuideIfNeed];
}

- (void)sceneDidEnterBackground:(UIScene *)scene {
    AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
    [appDelegate yyi_applicationDidEnterBackground:UIApplication.sharedApplication];
}

#pragma mark - URL

- (void)handleURL:(NSURL *)url {
    if ([YYILocalStorageManager share].shouldShowAgreement) {
        return;
    }
    AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
    [appDelegate handleSchemeWithURL:url];
}

- (NSMutableArray<NSURL *> *)pendingURLs {
    if (!_pendingURLs) {
        _pendingURLs = [NSMutableArray array];
    }
    return _pendingURLs;
}

@end
