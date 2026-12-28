//
//  AppDelegate+SchemeHandler.m
//  YYIKeyboard
//
//

#import "AppDelegate+SchemeHandler.h"
#import "UIApplication+Navigation.h"
#import <objc/runtime.h>
#import "YYISettingVC.h"
#import "YYILocalStorageManager.h"

@implementation AppDelegate (SchemeHandler)

- (BOOL)handleSchemeWithURL:(NSURL *)url {
    if ([url.host isEqualToString:@"pasteboardSetting"]) {
        // 跳到系统设置里的「语燕输入法」页面，用户在其中把「从其他 App 粘贴」改为「允许」
        NSURL *settingsURL = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
        [[UIApplication sharedApplication] openURL:settingsURL options:@{} completionHandler:nil];
        return YES;
    }

    if ([url.host isEqualToString:@"moreSetting"]) {
        self.presentedViewController = [YYISettingVC foceShow:^{
            if ([url.scheme isEqualToString:@"YYIInAPP"]) {
                return;
            }

            [UIApplication backToLatestApplication];
        }];
        return YES;
    }

    return NO;
}

UIBackgroundTaskIdentifier  taskID = 0 ;
- (void)yyi_applicationDidEnterBackground:(UIApplication *)application {
    [[UIApplication keyWindow] endEditing:YES];
    if (self.presentedViewController) {
        [self.presentedViewController dismissViewControllerAnimated:NO completion:nil];
    }
    //开启一个后台任务,防止在未完成的数据库任务被取消
    taskID = [[UIApplication sharedApplication] beginBackgroundTaskWithExpirationHandler:^{
         [[UIApplication sharedApplication] endBackgroundTask:taskID];
         taskID = UIBackgroundTaskInvalid;
     }];
}
- (void)yyi_applicationDidEnterForeground:(UIApplication *)application{
    if (taskID != UIBackgroundTaskInvalid) {
        [[UIApplication sharedApplication] endBackgroundTask:taskID];
        taskID = UIBackgroundTaskInvalid;
    }
    // 键盘扩展可能已改写 App Group 设置，回到前台时重建 defaults 实例以读到最新值
    [[YYILocalStorageManager share] reloadUserDefaults];
}

@end


