//
//  YYIEmptyView.m
//  Common
//
//

#import "YYIEmptyView.h"
#import "UIColor+YYIColor.h"

@interface YYIEmptyView ()

@end

@implementation YYIEmptyView
+ (YYIEmptyView *)emptyViewWithImage:(UIImage *)image message:(NSString *)message {
    YYIEmptyView *emptyView = [[YYIEmptyView alloc] init];
    emptyView.imageView.image = image;
    emptyView.messageLabel.text = message;
    return emptyView;
}
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}
- (void)setupUI {
    self.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    [self addSubview:self.imageView];
    [self addSubview:self.messageLabel];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.topOffset > 0) {
        CGSize size = [self.imageView intrinsicContentSize];
        CGFloat superWidth = CGRectGetWidth(self.bounds);
        CGFloat x =  (superWidth - size.width)/2.0;
        self.imageView.frame = CGRectMake(x, self.topOffset, size.width, size.height);
        self.messageLabel.frame = CGRectMake(0, CGRectGetMaxY(self.imageView.frame) + 8, CGRectGetWidth(self.bounds), 16);
    }else{
        CGFloat imageHeight = MIN(CGRectGetHeight(self.bounds), 105 + 18) - 18;
        CGFloat y = (CGRectGetHeight(self.bounds) - imageHeight - 20)/2.0;
        self.imageView.frame = CGRectMake(0, y, CGRectGetWidth(self.bounds), imageHeight);
        self.messageLabel.frame = CGRectMake(0, CGRectGetMaxY(self.imageView.frame) + 2, CGRectGetWidth(self.bounds), 16);
    }

}
#pragma mark - setter && getter
- (UILabel *)messageLabel {
    if (!_messageLabel) {
        _messageLabel = [[UILabel alloc] init];
        _messageLabel.font = [UIFont systemFontOfSize:12];
        _messageLabel.textAlignment = NSTextAlignmentCenter;
        _messageLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#5D5D5D" darkHexString:@"#A7A7AD"];
    }
    return _messageLabel;
}
- (UIImageView *)imageView {
    if (!_imageView) {
        _imageView = [[UIImageView alloc] init];
        _imageView.contentMode = UIViewContentModeScaleAspectFit;
    }
    return _imageView;
}
@end
