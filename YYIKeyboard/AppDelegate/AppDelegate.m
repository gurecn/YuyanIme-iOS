//
//  AppDelegate.m
//  YYIKeyboard
//
//

#import "AppDelegate.h"
#import "UIColor+YYIColorStandard.h"
#import "YYILocalStorageManager.h"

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

    // 创建数据库
    [[YYILocalStorageManager share] createDB];
    return YES;
}

@end
