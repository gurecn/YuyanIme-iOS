//
//  UIResponder+OpenURL.m
//  Keyboard
//
//

#import "UIResponder+OpenURL.h"
#import <objc/runtime.h>

@implementation UIResponder (OpenURL)
- (void)openMoreSetting {
    [self openUrl:@"moreSetting"];
}

- (void)openPasteboardSetting {
    [self openUrl:@"pasteboardSetting"];
}

- (void)openUrl:(NSString *)url {
    if (![url hasPrefix:@"YYIForKeyboard"]) {
        url = [NSString stringWithFormat:@"%@://%@", @"YYIForKeyboard", url];
    }
    Class applicationClass = NSClassFromString(@"UIApplication");
    UIResponder *responder = self;

    while ((responder = [responder nextResponder])) {
        // iOS 26 的 UIScene 也实现了 openURL:options:completionHandler:，
        // 但只是转发桩，调用即 doesNotRecognizeSelector 崩溃，必须跳过，只认 UIApplication
        if (applicationClass && ![responder isKindOfClass:applicationClass]) {
            continue;
        }

        NSString *target = url;
        if ([responder _isInHostAPP]) {
            target = [target stringByReplacingOccurrencesOfString:@"YYIForKeyboard" withString:@"YYIInAPP"];
        }
        NSURL *targetURL = [NSURL URLWithString:target];
        if (!targetURL) {
            continue;
        }

        // iOS 18 起 responder 链上的 openURL: 被系统停用（只返回 NO 并打日志），
        // 优先使用 openURL:options:completionHandler:；老系统回退到 openURL:
        SEL openSelector = NSSelectorFromString(@"openURL:options:completionHandler:");
        if ([responder respondsToSelector:openSelector]) {
            typedef void (*YYIOpenURLFunction)(id, SEL, NSURL *, NSDictionary *, void (^)(BOOL));
            YYIOpenURLFunction function = (YYIOpenURLFunction)[responder methodForSelector:openSelector];
            function(responder, openSelector, targetURL, @{}, ^(BOOL success) {
                if (!success) {
                    NSLog(@"YYI: openURL failed: %@", targetURL);
                }
            });
            return;
        }
        if ([responder respondsToSelector:@selector(openURL:)]) {
            [responder performSelector:@selector(openURL:) withObject:targetURL];
            return;
        }
    }

    NSLog(@"YYI: no UIApplication found in responder chain, cannot open %@", url);
}

- (BOOL)_isInHostAPP {
    unsigned int varCount;
    Ivar *vars = class_copyIvarList([self class], &varCount);
    BOOL isInHostApp = NO;
    for (int i = 0; i < varCount; i++) {
        Ivar var = vars[i];
        NSString *name = [[NSString alloc] initWithCString:ivar_getName(var) encoding:NSUTF8StringEncoding];
        if ([[name lowercaseString] containsString:@"bundleid"] ) {
            NSString *value = [self valueForKey:name];
            if ([value isEqualToString:@"com.yuyan.pinyin"]) {
                isInHostApp = YES;
                break;
            }
        }
    }
    free(vars);
    return isInHostApp;
}

@end
