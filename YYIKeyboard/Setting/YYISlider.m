//
//  YYISlider.m
//  KeyboardLayout
//
//

#import "YYISlider.h"


@interface YYISlider () {
    NSMutableArray *_layers;
    
}


@property (nonatomic, strong) UIImageView *thumbImageView;
@property (nonatomic, strong) CALayer *containerLayer;
@end

@implementation YYISlider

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
    CGFloat width = (CGRectGetWidth(self.bounds) - (_count - 1)) / _count;
    CGFloat y = (CGRectGetHeight(self.bounds) - 4) / 2;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.containerLayer.frame = CGRectMake(0, y, CGRectGetWidth(self.bounds), 4);
    for (NSInteger index = 0; index < _layers.count; index ++) {
        CALayer *layer = _layers[index];
        layer.frame = CGRectMake((width + 1) * index, 0, width, 4);
        layer.backgroundColor = index < _value ? _minimumTrackTintColor.CGColor : _maximumTrackTintColor.CGColor;
    }
    [CATransaction commit];
    
    if (_count > 0) {
        _thumbImageView.center = CGPointMake(CGRectGetWidth(self.bounds) / _count * self.value, CGRectGetHeight(self.bounds)/2.0);
    }
    
}
- (void)setupUI {
    _count = 4;
    _layers = [NSMutableArray array];
    [self.layer addSublayer:self.containerLayer];
    for (NSInteger index = 0; index < _count; index ++) {
        CALayer *layer = [[CALayer alloc] init];
        [self.containerLayer addSublayer:layer];
        [_layers addObject:layer];
    }
    [self addSubview:self.thumbImageView];
    
}
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self setNeedsLayout];
        }
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.value = [[touches anyObject] locationInView:self].x / CGRectGetWidth(self.bounds) * _count + 0.5;
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.value = [[touches anyObject] locationInView:self].x / CGRectGetWidth(self.bounds) * _count + 0.5;
}


#pragma mark - setter && getter
- (void)setValue:(NSInteger)value {
    value = MIN(value, _count);
    if (_value == value) {
        return;
    }
    _value = value;
    if (self.valueDidChanged) {
        self.valueDidChanged(_value);
    }
    
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (NSInteger index = 0; index < _layers.count; index ++) {
        CALayer *layer = _layers[index];
        layer.backgroundColor = index < _value ? _minimumTrackTintColor.CGColor : _maximumTrackTintColor.CGColor;
    }
    [CATransaction commit];
    if (_count > 0) {
        _thumbImageView.center = CGPointMake(CGRectGetWidth(self.bounds) / _count * value, CGRectGetHeight(self.bounds)/2.0);
    }
}

- (UIImageView *)thumbImageView {
    if (!_thumbImageView) {
        _thumbImageView = [[UIImageView alloc] init];
        _thumbImageView.image = [UIImage imageNamed:@"yyi_slider_thumb_white"];
        _thumbImageView.bounds = CGRectMake(0, 0, 24, 24);
    }
    return _thumbImageView;
    
}

- (CALayer *)containerLayer {
    if (!_containerLayer) {
        _containerLayer = [[CALayer alloc] init];
        _containerLayer.cornerRadius = 2;
        _containerLayer.backgroundColor = _spaceLineColor.CGColor;
        _containerLayer.masksToBounds = YES;
    }
    return _containerLayer;
}
- (void)setSpaceLineColor:(UIColor *)spaceLineColor {
    _spaceLineColor = spaceLineColor;
    _containerLayer.backgroundColor = _spaceLineColor.CGColor;
}
- (void)setCount:(NSInteger)count {
    if (_count == count) {
        return;
    }
    _count = count;
    [_layers makeObjectsPerformSelector:@selector(removeFromSuperlayer)];
    [_layers removeAllObjects];
    
    for (NSInteger index = 0; index < _count; index ++) {
        CALayer *layer = [[CALayer alloc] init];
        [self.containerLayer addSublayer:layer];
        [_layers addObject:layer];
    }
    
}
@end
