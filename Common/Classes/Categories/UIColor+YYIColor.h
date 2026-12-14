//
//  UIColor+YYIColor.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>



@interface UIColor (YYIColor)

/// #DBE2EC / #3A3A3C
+ (UIColor *)yyi_dividingLineColor;


/// #F7F7F7 / #242426
+ (UIColor *)yyi_grayColor;

/// #131415 / #F2F2F7
+ (UIColor *)yyi_textColor;

+ (UIColor *)yyi_colorWithHexString:(NSString *)hexString;

+ (UIColor *)yyi_colorWithLightHexString:(NSString *)lightHexString darkHexString:(NSString *)darkHexString;

+ (UIColor *)yyi_colorWithLightColor:(UIColor *)lightColor darkColor:(UIColor *)darkColor;

@end

