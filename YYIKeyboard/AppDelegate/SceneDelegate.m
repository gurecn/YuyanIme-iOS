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

static const NSTimeInterval kStartupScreenMinimumDuration = 1.0;
static const NSTimeInterval kStartupScreenFadeDuration = 0.25;

static UIViewController *YYIMakeRootViewController(void) {
    return [[YYINavViewController alloc] initWithRootViewController:[YYISettingVC new]];
}

@interface SceneDelegate ()
@property (nonatomic, strong) NSMutableArray<NSURL *> *pendingURLs;
@property (nonatomic, strong) UIView *startupScreenView;
@property (nonatomic, assign) BOOL startupScreenDismissScheduled;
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
    [self showStartupScreenInWindow:window];

    // 此时场景尚未激活，URL 延迟到 sceneDidBecomeActive 再处理
    for (UIOpenURLContext *context in connectionOptions.URLContexts) {
        [self.pendingURLs addObject:context.URL];
    }
}

- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)URLContexts {
    for (UIOpenURLContext *context in URLContexts) {
        if (scene.activationState == UISceneActivationStateForegroundActive && !self.startupScreenView) {
            [self handleURL:context.URL];
        } else {
            [self.pendingURLs addObject:context.URL];
        }
    }
}

- (void)sceneDidBecomeActive:(UIScene *)scene {
    AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
    [appDelegate yyi_applicationDidEnterForeground:UIApplication.sharedApplication];

    if (self.startupScreenView) {
        // 启动页展示期间先不处理跳转与引导，避免弹出的页面盖住启动页
        __weak typeof(self) weakSelf = self;
        [self scheduleStartupScreenDismiss:^{
            [weakSelf handlePendingURLs];
            [weakSelf scheduleGuideCheck];
        }];
        return;
    }
    [self handlePendingURLs];
    [self scheduleGuideCheck];
}

- (void)handlePendingURLs {
    for (NSURL *url in self.pendingURLs) {
        [self handleURL:url];
    }
    [self.pendingURLs removeAllObjects];
}

- (void)scheduleGuideCheck {
    // 键盘状态查询（activeInputModes / textInputMode）是主线程同步调用，真机上较耗时，延后避免阻塞启动
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [YYIKeyboardGuideVC showGuideIfNeed];
    });
}

- (void)sceneDidEnterBackground:(UIScene *)scene {
    AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
    [appDelegate yyi_applicationDidEnterBackground:UIApplication.sharedApplication];
}

#pragma mark - Startup Screen

// 系统 LaunchScreen 在首帧渲染后立即消失，内容一闪而过；这里铺一层同样的视图保留最短展示时长
- (void)showStartupScreenInWindow:(UIWindow *)window {
    if (self.startupScreenView) {
        return;
    }
    UIView *startupScreen = [[UIView alloc] init];
    startupScreen.backgroundColor = [UIColor systemBackgroundColor];
    startupScreen.translatesAutoresizingMaskIntoConstraints = NO;

    UIImageView *centerImageView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"yyi_launch_center"]];
    centerImageView.contentMode = UIViewContentModeScaleAspectFit;
    centerImageView.translatesAutoresizingMaskIntoConstraints = NO;

    [startupScreen addSubview:centerImageView];
    [window addSubview:startupScreen];

    [NSLayoutConstraint activateConstraints:@[
        [startupScreen.topAnchor constraintEqualToAnchor:window.topAnchor],
        [startupScreen.bottomAnchor constraintEqualToAnchor:window.bottomAnchor],
        [startupScreen.leadingAnchor constraintEqualToAnchor:window.leadingAnchor],
        [startupScreen.trailingAnchor constraintEqualToAnchor:window.trailingAnchor],

        [centerImageView.centerXAnchor constraintEqualToAnchor:startupScreen.centerXAnchor],
        [centerImageView.centerYAnchor constraintEqualToAnchor:startupScreen.centerYAnchor],
    ]];
    self.startupScreenView = startupScreen;
}

- (void)scheduleStartupScreenDismiss:(void (^)(void))completion {
    if (!self.startupScreenView || self.startupScreenDismissScheduled) {
        return;
    }
    self.startupScreenDismissScheduled = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kStartupScreenMinimumDuration * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIView *startupScreen = weakSelf.startupScreenView;
        weakSelf.startupScreenView = nil;
        if (!startupScreen) {
            if (completion) {
                completion();
            }
            return;
        }
        [UIView animateWithDuration:kStartupScreenFadeDuration animations:^{
            startupScreen.alpha = 0;
        } completion:^(BOOL finished) {
            [startupScreen removeFromSuperview];
            if (completion) {
                completion();
            }
        }];
    });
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
