//
//  YYIGradientView.m
//  Common
//
//

#import "YYIGradientView.h"

@interface YYIGradientView ()
@property (nonatomic, strong) CAGradientLayer *gradientLayer;

@end

@implementation YYIGradientView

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
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (_isEnable) {
        self.gradientLayer.colors = @[(id)self.startColor.CGColor,(id)self.endColor.CGColor];
    } else {
        self.gradientLayer.colors = @[(id)self.disableColor.CGColor,(id)self.disableColor.CGColor];
    }
    self.gradientLayer.frame = self.bounds;
    [CATransaction commit];
}

- (void)setupUI {
    _isEnable = YES;
    [self.layer insertSublayer:self.gradientLayer atIndex:0];
}
#pragma mark - setter && getter
- (CAGradientLayer *)gradientLayer {
    if (!_gradientLayer) {
        _gradientLayer = [CAGradientLayer layer];
        _gradientLayer.startPoint = CGPointMake(0.5, 0);
        _gradientLayer.endPoint = CGPointMake(0.5, 1);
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
}
- (UIColor *)disableColor {
    if (!_disableColor) {
        _disableColor = [UIColor clearColor];
    }
    return _disableColor;
}
- (void)setIsEnable:(BOOL)isEnable {
    _isEnable = isEnable;
    if (isEnable) {
        self.gradientLayer.colors = @[(id)self.startColor.CGColor,(id)self.endColor.CGColor];
    } else {
        self.gradientLayer.colors = @[(id)self.disableColor.CGColor,(id)self.disableColor.CGColor];
    }
}

@end
