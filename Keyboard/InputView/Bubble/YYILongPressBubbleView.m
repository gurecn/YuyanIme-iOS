//
//  YYILongPressBubbleView.m
//  Keyboard
//
//

#import "YYILongPressBubbleView.h"
#import "UIColor+YYIColorStandard.h"
#import "UIColor+YYIColor.h"
#import "YYIGradientView.h"
@interface YYILongPressBubbleView (){
    CGFloat _width;
    NSMutableArray <UILabel *> *_labels;

}
@property (nonatomic, strong) YYIGradientView *indicatorView;
@end

static CGFloat kIndicatorViewWidth = 33;
@implementation YYILongPressBubbleView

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
    CGFloat x = 5;
    UILabel *selectedLabel;
    for (NSInteger index = 0; index < _labels.count; index++) {
        UILabel *label = _labels[index];
        label.frame = CGRectMake(x, 0, CGRectGetWidth(label.bounds) + 16, CGRectGetHeight(self.bounds));
        x = CGRectGetMaxX(label.frame);
        if (_selectedIndex == index) {
            selectedLabel = label;
        }
    }

    if (selectedLabel) {
        self.indicatorView.frame = [self indicatorFrameForLabel:selectedLabel];
        selectedLabel.textColor = [UIColor whiteColor];
        selectedLabel.font = [UIFont systemFontOfSize:25 weight:UIFontWeightMedium];
    }
}

/// 单条目（如长按 Shift 的「直输模式/拼写模式」）让高亮胶囊覆盖整段文字，避免白字落在白底上
- (CGFloat)indicatorWidthForLabel:(UILabel *)label {
    if (_labels.count == 1) {
        return MAX(kIndicatorViewWidth, CGRectGetWidth(label.frame) - 16);
    }
    return kIndicatorViewWidth;
}

- (CGRect)indicatorFrameForLabel:(UILabel *)label {
    CGFloat width = [self indicatorWidthForLabel:label];
    return CGRectMake(CGRectGetMinX(label.frame) + (CGRectGetWidth(label.frame) - width) / 2.0,
                      5,
                      width,
                      CGRectGetHeight(self.bounds) - 10);
}

- (CGSize)sizeThatFits:(CGSize)size {
    return CGSizeMake(_width, size.height);
}

#pragma mark - Actions
- (void)setupUI {
    _labels = [NSMutableArray array];
    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = 0.3;
    self.layer.shadowOffset = CGSizeZero;
    self.layer.shadowRadius = 2;
    self.layer.cornerRadius = 4;
    [self addSubview:self.indicatorView];

}

- (NSInteger)selectedIndexAtPoint:(CGPoint)point {

    UILabel *selectedLabel;
    for (UILabel *label in _labels) {
        if (CGRectContainsPoint(label.frame, CGPointMake(point.x, 0))) {
            selectedLabel = label;
            label.textColor = [UIColor whiteColor];
            label.font = [UIFont systemFontOfSize:25 weight:UIFontWeightMedium];
        } else {
            label.textColor = [UIColor black_1];
            label.font = [UIFont systemFontOfSize:25];
        }
    }
    if (selectedLabel == nil) {
        if (point.x < CGRectGetMinX(_labels.firstObject.frame)) {
            selectedLabel = _labels.firstObject;
        } else if (point.x > CGRectGetMaxX(_labels.lastObject.frame)) {
            selectedLabel = _labels.lastObject;
        }
    }

    if (selectedLabel == nil) {
        return -1;
    }
    
    selectedLabel.textColor = [UIColor whiteColor];
    _selectedIndex = selectedLabel.tag;
    self.indicatorView.frame = [self indicatorFrameForLabel:selectedLabel];
    return _selectedIndex;
}

- (UILabel *)labelWithText:(NSString *)text {
    UILabel *label = [[UILabel alloc] init];
    label.font = [UIFont systemFontOfSize:25];
    label.textColor = [UIColor black_1];
    label.textAlignment = NSTextAlignmentCenter;
    label.text = text;
    [label sizeToFit];
    return label;
}

#pragma mark - setter && getter
- (void)setTitles:(NSArray *)titles {
    _titles = [titles copy];
    _width = 30;
    [_labels makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [_labels removeAllObjects];
    if (_titles.count == 1) {
        _width = 26;
    }
    for (NSInteger index = 0; index < _titles.count; index++) {
        NSString *title = _titles[index];
        UILabel *label = [self labelWithText:title];
        label.tag = index;
        _width += CGRectGetWidth(label.bounds);
        [_labels addObject:label];
        [self addSubview:label];
    }

    _width += (_titles.count - 1) * 16;
    self.frame = CGRectMake(0, 0, _width, 60);
}

- (YYIGradientView *)indicatorView {
    if (!_indicatorView) {
        _indicatorView = [[YYIGradientView alloc] init];
        _indicatorView.startColor = [UIColor yyi_colorWithHexString:@"#2891FF"];
        _indicatorView.endColor = [UIColor yyi_colorWithHexString:@"#2869FF"];
        _indicatorView.radius = 3;
        
    }
    return _indicatorView;
}

@end
