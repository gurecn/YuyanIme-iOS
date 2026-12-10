//
//  AppDelegate+SchemeHandler.m
//  YYIKeyboard
//
//

#import "AppDelegate+SchemeHandler.h"
#import "UIApplication+Navigation.h"
#import <objc/runtime.h>
#import "YYISettingVC.h"

@implementation AppDelegate (SchemeHandler)

- (BOOL)handleSchemeWithURL:(NSURL *)url {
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
}

@end


