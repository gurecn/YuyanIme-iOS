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

/// 设置页页面底色 #F5F5F5 / #000000
+ (UIColor *)yyi_pageBackgroundColor;

/// 卡片 / 单元格 / 导航栏底色 #FFFFFF / #1C1C1E
+ (UIColor *)yyi_cardBackgroundColor;

/// 次级说明文字 #888888 / #8E8E93
+ (UIColor *)yyi_detailColor;

/// 不可用文字 #B8B8B8 / #5D5D5D
+ (UIColor *)yyi_disabledTextColor;

/// 行尾箭头 / 弱图标 #888888 / #8E8E93
+ (UIColor *)yyi_arrowColor;

/// 列表分隔线 #E9EBF0 / #3A3A3C
+ (UIColor *)yyi_separatorColor;

/// 强调色（开关、滑杆、选中） #2891FF / #4C8DFF
+ (UIColor *)yyi_accentColor;

/// 滑杆轨道 #E8E8E8 / #48484A
+ (UIColor *)yyi_trackColor;

/// 开关关闭轨道 / 未选中底 #E9E9EA / #39393D
+ (UIColor *)yyi_trackOffColor;

/// 协议与隐私正文 #333333 / #D1D1D6
+ (UIColor *)yyi_bodyColor;

/// 引导页背景 #FFFFFF / #1C1C1E
+ (UIColor *)yyi_guideBackgroundColor;

/// 引导卡片底色 #F6F7F9 / #2C2C2E
+ (UIColor *)yyi_guideCardColor;

/// 输入框 / 未选芯片底色 #F2F3F5 / #2C2C2E
+ (UIColor *)yyi_fieldBackgroundColor;

/// 引导输入框描边 #D1D1D5 / #48484A
+ (UIColor *)yyi_guideBorderColor;

/// 引导页关闭按钮 #9A9A9A / #8E8E93
+ (UIColor *)yyi_closeColor;

/// 链接 #0251FF / #4C8DFF
+ (UIColor *)yyi_linkColor;

+ (UIColor *)yyi_colorWithHexString:(NSString *)hexString;

+ (UIColor *)yyi_colorWithLightHexString:(NSString *)lightHexString darkHexString:(NSString *)darkHexString;

+ (UIColor *)yyi_colorWithLightColor:(UIColor *)lightColor darkColor:(UIColor *)darkColor;

@end

