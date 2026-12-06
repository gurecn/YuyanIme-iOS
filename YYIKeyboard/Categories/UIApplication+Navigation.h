//
//  UIApplication+Navigation.h
//  YYIKeyboard
//
//

#import <UIKit/UIKit.h>

@interface UIApplication (Navigation)
+ (BOOL)backToLatestApplication;
+ (UIViewController *)topMostViewController;
+ (UIWindow *)keyWindow;
@end


