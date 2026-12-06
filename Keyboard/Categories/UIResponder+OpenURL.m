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

- (void)openUrl:(NSString *)url {
    if (![url hasPrefix:@"YYIForKeyboard"]) {
        url = [NSString stringWithFormat:@"%@://%@", @"YYIForKeyboard", url];
    }
    UIResponder *responder = self;

    while ((responder = [responder nextResponder])) {
        if ([responder _isInHostAPP]) {
            url = [url stringByReplacingOccurrencesOfString:@"YYIForKeyboard" withString:@"YYIInAPP"];
        }
       NSString * urlcodingString =  [url stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
        if ([responder respondsToSelector:@selector(openURL:)]) {
            [responder performSelector:@selector(openURL:) withObject:[NSURL URLWithString:urlcodingString]];
        }
    }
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

