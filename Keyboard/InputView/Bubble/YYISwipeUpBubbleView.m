//
//  YYISwipeUpBubbleView.m
//  Keyboard
//
//

#import "YYISwipeUpBubbleView.h"


@interface YYISwipeUpBubbleView ()
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, strong) UIImageView *imageView;
@end

@implementation YYISwipeUpBubbleView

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
    
    self.imageView.frame = self.bounds;
    self.label.frame = CGRectMake(0, 10, CGRectGetWidth(self.bounds), 31);
}

- (void)setupUI {
    [self addSubview:self.imageView];
    [self addSubview:self.label];
}

#pragma mark - setter && getter
- (void)setTitle:(NSString *)title {
    _title = [title copy];
    self.label.text = _title;
    [self.label sizeToFit];
}

- (UILabel *)label {
    if (!_label) {
        _label = [[UILabel alloc] init];
        _label.font = [UIFont systemFontOfSize:25 weight:UIFontWeightMedium];
        _label.textColor = [UIColor whiteColor];
        _label.textAlignment = NSTextAlignmentCenter;
    }
    return _label;
}
- (UIImageView *)imageView {
    if (!_imageView) {
        _imageView = [[UIImageView alloc] init];
        _imageView.contentMode = UIViewContentModeScaleAspectFit;
        _imageView.image = [UIImage imageNamed:@"yyi_kb_down_arr"];
    }
    return _imageView;
}
@end
