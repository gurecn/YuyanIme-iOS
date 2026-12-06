//
//  YYIGradientButton.m
//  YYIKeyboard
//
//

#import "YYIGradientButton.h"
#import "UIColor+YYIColor.h"

@interface YYIGradientButton ()
@property (nonatomic, strong) CAGradientLayer *gradientLayer;

@end

@implementation YYIGradientButton
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self setupUI];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.gradientLayer.frame = self.bounds;
}
-(void)drawRect:(CGRect)rect{
    [super drawRect:rect];
    if (_isEnabledStatus) {
        self.gradientLayer.colors = @[(id)self.startColor.CGColor,(id)self.endColor.CGColor];
    } else {
        if (self.disableColors) {
            self.gradientLayer.colors = self.disableColors;
        }else{
            self.gradientLayer.colors = @[(id)self.disableColor.CGColor,(id)self.disableColor.CGColor];
        }
        
    }
}
- (void)setupUI {
    _isEnabledStatus = YES;
    [self.layer insertSublayer:self.gradientLayer atIndex:0];
}
#pragma mark - setter && getter
- (CAGradientLayer *)gradientLayer {
    if (!_gradientLayer) {
        _gradientLayer = [CAGradientLayer layer];
        _gradientLayer.startPoint = CGPointMake(0, 0);
        _gradientLayer.endPoint = CGPointMake(1, 1);
    }
    return _gradientLayer;
}
- (UIColor *)startColor {
    if (!_startColor) {
        _startColor = [UIColor clearColor];
    }
    return _startColor;
}
- (UIColor *)endColor {
    if (!_endColor) {
        _endColor = [UIColor clearColor];
    }
    
    return _endColor;
}
- (void)setRadius:(CGFloat)radius {
    _radius = radius;
    self.gradientLayer.cornerRadius = _radius;
    self.gradientLayer.masksToBounds  = YES;
    self.layer.cornerRadius  = _radius;
    self.layer.masksToBounds = YES;
}
- (UIColor *)disableColor {
    if (!_disableColor) {
        _disableColor = [UIColor clearColor];
    }
    return _disableColor;
}
- (void)setIsEnabledStatus:(BOOL)isEnabledStatus {
    _isEnabledStatus = isEnabledStatus;
    if (_isEnabledStatus) {
        self.gradientLayer.colors = @[(id)self.startColor.CGColor,(id)self.endColor.CGColor];
    } else {
        if (self.disableColors) {
            self.gradientLayer.colors = self.disableColors;
        }else{
            self.gradientLayer.colors = @[(id)self.disableColor.CGColor,(id)self.disableColor.CGColor];
        }
    }
    [self setNeedsDisplay];
}

@end
