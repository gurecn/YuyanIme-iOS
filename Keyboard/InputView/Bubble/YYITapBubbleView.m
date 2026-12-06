//
//  YYITapBubbleView.m
//  Keyboard
//
//

#import "YYITapBubbleView.h"
#import "UIColor+YYIColorStandard.h"

@interface YYITapBubbleView ()
@property (nonatomic, strong) CAShapeLayer *shapeLayer;
@property (nonatomic, strong) UILabel *label;
@end
@implementation YYITapBubbleView

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    UIBezierPath *path = [UIBezierPath bezierPath];
    CGFloat topRadius = 10;
    
    
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    
    [path moveToPoint:CGPointMake(topRadius, 0)];
    [path addLineToPoint:CGPointMake(width - topRadius, 0)];
    
    // 右上角
    [path addCurveToPoint:CGPointMake(width, topRadius) controlPoint1:CGPointMake(width - topRadius / 2, 0) controlPoint2:CGPointMake(width, topRadius / 2)];
    
    CGFloat bubbleHeight = CGRectGetHeight(self.bounds) / 5.0 * 3;
    
    CGFloat bubbleHeaderHeight = bubbleHeight - 16;
    
    [path addLineToPoint:CGPointMake(width, bubbleHeaderHeight)];
    
    
    CGFloat targetViewWidth = width - 20;
    CGFloat offset = (width - targetViewWidth ) / 2.0;
    // 右中间
    [path addCurveToPoint:CGPointMake(width - offset, bubbleHeight) controlPoint1:CGPointMake(width, bubbleHeaderHeight + topRadius / 2) controlPoint2:CGPointMake(width - offset, bubbleHeight - topRadius / 2)];
    
    [path addLineToPoint:CGPointMake(width - offset, height - topRadius)];
    
    // 右下角
    [path addCurveToPoint:CGPointMake(width - offset - topRadius, height) controlPoint1:CGPointMake(width - offset, height) controlPoint2:CGPointMake(width - offset, height)];
    
    [path addLineToPoint:CGPointMake(offset + topRadius, height)];
    
    // 左下角
    [path addCurveToPoint:CGPointMake(offset, height - topRadius) controlPoint1:CGPointMake(offset, height) controlPoint2:CGPointMake(offset, height)];
    
    [path addLineToPoint:CGPointMake(offset, bubbleHeight)];
    
    // 左中间
    [path addCurveToPoint:CGPointMake(0, bubbleHeaderHeight) controlPoint1:CGPointMake(offset, bubbleHeight - topRadius / 2) controlPoint2:CGPointMake(0, bubbleHeaderHeight + topRadius / 2)];
    
   
    [path addLineToPoint:CGPointMake(0, topRadius)];
    
    [path addCurveToPoint:CGPointMake(topRadius, 0) controlPoint1:CGPointMake(0, topRadius / 2) controlPoint2:CGPointMake(topRadius / 2, 0)];
    
    
    self.shapeLayer.path = path.CGPath;
    self.shapeLayer.frame = self.bounds;
    self.label.frame = CGRectMake(0, 0, width, bubbleHeight);
    
}
- (void)setupUI {
    [self.layer addSublayer:self.shapeLayer];
    [self addSubview:self.label];
}
#pragma mark - setter && getter
- (CAShapeLayer *)shapeLayer {
    if (!_shapeLayer) {
        _shapeLayer = [CAShapeLayer layer];
        _shapeLayer.lineWidth = 1;
        
        _shapeLayer.fillColor = [UIColor whiteColor].CGColor;
        _shapeLayer.shadowColor = [UIColor blackColor].CGColor;
        _shapeLayer.shadowOffset = CGSizeZero;
        _shapeLayer.shadowRadius = 1;
        _shapeLayer.shadowOpacity = 0.3;
    }
    return _shapeLayer;
}
- (UILabel *)label {
    if (!_label) {
        _label = [[UILabel alloc] init];
        _label.font = [UIFont systemFontOfSize:25];
        _label.textColor = [UIColor black_1];
        _label.textAlignment = NSTextAlignmentCenter;
    }
    return _label;
}
- (void)setTitle:(NSString *)title {
    _title = [title copy];
    self.label.text = _title;
}
@end
