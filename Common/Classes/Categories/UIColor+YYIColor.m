//
//  UIColor+YYIColor.m
//  Keyboard
//
//

#import "UIColor+YYIColor.h"

@implementation UIColor (YYIColor)
+ (UIColor *)yyi_dividingLineColor {
    return [self yyi_colorWithLightHexString:@"DBE2EC" darkHexString:@"3A3A3C"];
}
+ (UIColor *)yyi_grayColor {
    return [self yyi_colorWithLightHexString:@"#F7F7F7" darkHexString:@"#242426"];
}
+ (UIColor *)yyi_textColor {
    return [self yyi_colorWithLightHexString:@"#131415" darkHexString:@"#F2F2F7"];
}
+ (UIColor *)yyi_pageBackgroundColor {
    return [self yyi_colorWithLightHexString:@"#F5F5F5" darkHexString:@"#000000"];
}
+ (UIColor *)yyi_cardBackgroundColor {
    return [self yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
}
+ (UIColor *)yyi_detailColor {
    return [self yyi_colorWithLightHexString:@"#888888" darkHexString:@"#8E8E93"];
}
+ (UIColor *)yyi_disabledTextColor {
    return [self yyi_colorWithLightHexString:@"#B8B8B8" darkHexString:@"#5D5D5D"];
}
+ (UIColor *)yyi_arrowColor {
    return [self yyi_colorWithLightHexString:@"#888888" darkHexString:@"#8E8E93"];
}
+ (UIColor *)yyi_separatorColor {
    return [self yyi_colorWithLightHexString:@"#E9EBF0" darkHexString:@"#3A3A3C"];
}
+ (UIColor *)yyi_accentColor {
    return [self yyi_colorWithLightHexString:@"#2891FF" darkHexString:@"#4C8DFF"];
}
+ (UIColor *)yyi_trackColor {
    return [self yyi_colorWithLightHexString:@"#E8E8E8" darkHexString:@"#48484A"];
}
+ (UIColor *)yyi_trackOffColor {
    return [self yyi_colorWithLightHexString:@"#E9E9EA" darkHexString:@"#39393D"];
}
+ (UIColor *)yyi_bodyColor {
    return [self yyi_colorWithLightHexString:@"#333333" darkHexString:@"#D1D1D6"];
}
+ (UIColor *)yyi_guideBackgroundColor {
    return [self yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
}
+ (UIColor *)yyi_guideCardColor {
    return [self yyi_colorWithLightHexString:@"#F6F7F9" darkHexString:@"#2C2C2E"];
}
+ (UIColor *)yyi_fieldBackgroundColor {
    return [self yyi_colorWithLightHexString:@"#F2F3F5" darkHexString:@"#2C2C2E"];
}
+ (UIColor *)yyi_guideBorderColor {
    return [self yyi_colorWithLightHexString:@"#D1D1D5" darkHexString:@"#48484A"];
}
+ (UIColor *)yyi_closeColor {
    return [self yyi_colorWithLightHexString:@"#9A9A9A" darkHexString:@"#8E8E93"];
}
+ (UIColor *)yyi_linkColor {
    return [self yyi_colorWithLightHexString:@"#0251FF" darkHexString:@"#4C8DFF"];
}
+ (UIColor *)yyi_colorWithLightHexString:(NSString *)lightHexString darkHexString:(NSString *)darkHexString {
    UIColor *lightColor = [self yyi_colorWithHexString:lightHexString];
    UIColor *darkColor = [self yyi_colorWithHexString:darkHexString];
    if (!lightColor || !darkColor) {
        return lightColor ?: darkColor;
    }
    return [self yyi_colorWithLightColor:lightColor darkColor:darkColor];
}
+ (UIColor *)yyi_colorWithLightColor:(UIColor *)lightColor darkColor:(UIColor *)darkColor {
    if (@available(iOS 13.0, *)) {
        return [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
            if (traits.userInterfaceStyle == UIUserInterfaceStyleDark) {
                return darkColor ?: lightColor;
            }
            return lightColor ?: darkColor;
        }];
    }
    return lightColor ?: darkColor;
}
#pragma mark - Helper
+ (UIColor *)yyi_colorWithHexString:(NSString *)hexString {
    CGFloat alpha, red, blue, green;

    NSString *colorString = [[hexString stringByReplacingOccurrencesOfString:@"#" withString:@""] uppercaseString];
    switch ([colorString length]) {
        case 3: // #RGB
        {
            alpha = 1.0f;
            red = [self yyi_colorComponentFrom:colorString start:0 length:1];
            green = [self yyi_colorComponentFrom:colorString start:1 length:1];
            blue = [self yyi_colorComponentFrom:colorString start:2 length:1];
            break;
        }

        case 4: // #ARGB
        {
            alpha = [self yyi_colorComponentFrom:colorString start:0 length:1];
            red = [self yyi_colorComponentFrom:colorString start:1 length:1];
            green = [self yyi_colorComponentFrom:colorString start:2 length:1];
            blue = [self yyi_colorComponentFrom:colorString start:3 length:1];
            break;
        }

        case 6: // #RRGGBB
        {
            alpha = 1.0f;
            red = [self yyi_colorComponentFrom:colorString start:0 length:2];
            green = [self yyi_colorComponentFrom:colorString start:2 length:2];
            blue = [self yyi_colorComponentFrom:colorString start:4 length:2];
            break;
        }

        case 8: // #AARRGGBB
        {
            alpha = [self yyi_colorComponentFrom:colorString start:0 length:2];
            red = [self yyi_colorComponentFrom:colorString start:2 length:2];
            green = [self yyi_colorComponentFrom:colorString start:4 length:2];
            blue = [self yyi_colorComponentFrom:colorString start:6 length:2];
            break;
        }
        default:
            return nil;
    }
    return [UIColor colorWithRed:red green:green blue:blue alpha:alpha];
}

+ (CGFloat)yyi_colorComponentFrom:(NSString *)string start:(NSUInteger)start length:(NSUInteger)length {
    NSString *substring = [string substringWithRange:NSMakeRange(start, length)];
    NSString *fullHex = length == 2 ? substring : [NSString stringWithFormat:@"%@%@", substring, substring];
    unsigned hexComponent;
    [[NSScanner scannerWithString:fullHex] scanHexInt:&hexComponent];
    return hexComponent / 255.0;
}

@end

