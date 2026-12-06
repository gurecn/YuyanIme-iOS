//
//  YYIGradientButton.h
//  YYIKeyboard
//
//

#import <UIKit/UIKit.h>


@interface YYIGradientButton : UIButton
@property (nonatomic, strong) IBInspectable UIColor *startColor;
@property (nonatomic, strong) IBInspectable UIColor *endColor;
@property (nonatomic, strong) IBInspectable UIColor *disableColor;
@property (nonatomic, assign) IBInspectable CGFloat radius;
@property (nonatomic, strong) NSArray*disableColors;

@property (nonatomic, assign) BOOL isEnabledStatus;
@end

