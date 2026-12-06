//
//  AppDelegate+SchemeHandler.h
//  YYIKeyboard
//
//

#import "AppDelegate.h"

@interface AppDelegate (SchemeHandler)
- (BOOL)handleSchemeWithURL:(NSURL *)url;

- (void)yyi_applicationDidEnterBackground:(UIApplication *)application;
- (void)yyi_applicationDidEnterForeground:(UIApplication *)application;

@end

