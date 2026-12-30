//
//  UIResponder+OpenURL.m
//  Keyboard
//
//

#import "UIResponder+OpenURL.h"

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
        if (applicationClass && ![responder isKindOfClass:applicationClass]) {
            continue;
        }

        NSURL *targetURL = [NSURL URLWithString:url];
        if (!targetURL) {
            continue;
        }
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

@end
