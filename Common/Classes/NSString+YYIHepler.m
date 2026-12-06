//


#import "NSString+YYIHepler.h"

@implementation NSString (YYIHepler)

+ (BOOL)isEmpty:(NSString *)str {
    if (nil == str || ![str isKindOfClass:[NSString class]]) {
        return YES;
    }
    NSString *trimed = [str stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return trimed.length == 0;
}

@end
