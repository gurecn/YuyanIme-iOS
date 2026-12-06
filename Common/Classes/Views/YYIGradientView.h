//
//  YYIGradientView.h
//  Common
//
//

#import <UIKit/UIKit.h>

@interface YYIGradientView : UIView
@property (nonatomic, strong) IBInspectable UIColor *startColor;
@property (nonatomic, strong) IBInspectable UIColor *endColor;
@property (nonatomic, strong) IBInspectable UIColor *disableColor;
@property (nonatomic, assign) IBInspectable CGFloat radius;

@property (nonatomic, assign) BOOL isEnable;
@end

