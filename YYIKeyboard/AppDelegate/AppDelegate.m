//
//  AppDelegate.m
//  YYIKeyboard
//
//

#import "AppDelegate.h"
#import "AppDelegate+SchemeHandler.h"
#import "YYINavViewController.h"
#import "YYISettingVC.h"
#import "UIColor+YYIColorStandard.h"
#import "YYIKeyboardGuideVC.h"
#import "YYILocalStorageManager.h"
#import "YYIAgreementVC.h"

static UIViewController *YYIMakeRootViewController(void) {
    return [[YYINavViewController alloc] initWithRootViewController:[YYISettingVC new]];
}

@implementation AppDelegate

#pragma mark - delegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    // 修改主题色
    [UIView appearance].tintColor = [UIColor blue_1];

#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 150000
    // iOS 15 适配
    if (@available(iOS 15.0, *)) {
        // 清理区头默认填充
        [UITableView appearance].sectionHeaderTopPadding = 0;
    }
#endif

    UIWindow *window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    [window makeKeyAndVisible];
    self.window = window;
    // 创建数据库
    [[YYILocalStorageManager share] createDB];

    if ([YYILocalStorageManager share].shouldShowAgreement) {
        YYIAgreementVC *vc = [[YYIAgreementVC alloc] init];
        __weak typeof(window)wWindow = window;
        vc.complete = ^{
            wWindow.rootViewController = YYIMakeRootViewController();
            [[YYILocalStorageManager share] agreeToTheAgreement];
        };
        window.rootViewController = vc;
        return NO;
    } else {
        window.rootViewController = YYIMakeRootViewController();
    }
    return YES;
}

- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
    if ([YYILocalStorageManager share].shouldShowAgreement) {
        return NO;
    }
    if ([self handleSchemeWithURL:url]) {
        return YES;
    }
    return NO;
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    [self yyi_applicationDidEnterForeground:application];
    [YYIKeyboardGuideVC showGuideIfNeed];
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    [self yyi_applicationDidEnterBackground:application];
}

@end
