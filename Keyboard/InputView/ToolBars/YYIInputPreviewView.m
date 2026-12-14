//
//  YYIInputPreviewView.m
//  YYIKeyboard
//
//

#import "YYIInputPreviewView.h"
#import "UIColor+YYIColor.h"
#import "UIScrollView+YYIScrollEdgeEffect.h"

@interface YYIUnderLineLabel : UILabel

@end

@interface YYIInputPreviewView ()
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UILabel *label;
@end

@implementation YYIInputPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUIs];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self setupUIs];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.scrollView.frame = CGRectMake(12, 0, CGRectGetWidth(self.bounds) - 24, CGRectGetHeight(self.bounds));
    [self.scrollView yyi_disableTopScrollEdgeEffect];
}
#pragma mark - Actions

#pragma mark - UIs
- (void)setupUIs {
    [self addSubview:self.scrollView];
    [self.scrollView addSubview:self.label];
}
#pragma mark - setter && getter
- (UIScrollView *)scrollView {
    if (!_scrollView) {
        _scrollView = [[UIScrollView alloc] init];
        _scrollView.showsHorizontalScrollIndicator = NO;
    }
    return _scrollView;
}

- (UILabel *)label {
    if (!_label) {
        _label = [[YYIUnderLineLabel alloc] init];
        _label.textColor = [UIColor yyi_textColor];
        _label.font = [UIFont systemFontOfSize:14];
    }
    return _label;
}
- (void)setContent:(NSString *)content {
    _content = [content copy];
    self.hidden = content.length == 0;
    self.label.text = _content;
    [_label sizeToFit];
    self.scrollView.contentSize = CGSizeMake(CGRectGetWidth(_label.frame), CGRectGetHeight(self.bounds));
    _label.frame = CGRectMake(0, 0, CGRectGetWidth(_label.frame), CGRectGetHeight(self.bounds));
}
- (void)setUnderLineRange:(NSRange)underLineRange {
    _underLineRange = underLineRange;
    
    if (_underLineRange.location != NSNotFound && _underLineRange.length > 0 && _content.length >= _underLineRange.location + _underLineRange.length) {
        NSMutableAttributedString *attStr = [[NSMutableAttributedString alloc] initWithString:_content];
        [attStr addAttributes:@{NSUnderlineColorAttributeName:[UIColor yyi_textColor]} range:underLineRange];
        self.label.attributedText = attStr;
    }
}
@end


@implementation YYIUnderLineLabel

- (void)drawRect:(CGRect)rect {
    
    NSAttributedString *attStr = [self attributedText];
    
    UIFont *font = self.font;
    
    [attStr enumerateAttribute:NSUnderlineColorAttributeName inRange:NSMakeRange(0, attStr.length) options:NSAttributedStringEnumerationLongestEffectiveRangeNotRequired usingBlock:^(id  _Nullable value, NSRange range, BOOL * _Nonnull stop) {
        UIColor *color = (UIColor *)value;
        if (color) {
            CGContextRef contextRef = UIGraphicsGetCurrentContext();
            CGFloat Y =  CGRectGetHeight(rect) - 4;
            NSString *string = [attStr.string substringWithRange:NSMakeRange(0, range.location)];
            CGRect preTextRect = [string boundingRectWithSize:CGSizeMake(CGRectGetWidth(self.frame), CGRectGetHeight(self.frame)) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName:font} context:nil];
            CGFloat X = CGRectGetWidth(preTextRect);

            NSString *subString = [attStr.string substringWithRange:range];
            CGRect textRect = [subString boundingRectWithSize:CGSizeMake(CGRectGetWidth(self.frame), CGRectGetHeight(self.frame)) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName:font} context:nil];
            UIColor *resolvedColor = color;
            if (@available(iOS 13.0, *)) {
                resolvedColor = [color resolvedColorWithTraitCollection:self.traitCollection];
            }
            CGContextSetStrokeColorWithColor(contextRef, resolvedColor.CGColor);
            CGContextSetLineWidth(contextRef, 1);
            CGContextMoveToPoint(contextRef, X, Y);
            CGContextAddLineToPoint(contextRef, textRect.size.width + X , Y);
            CGContextClosePath(contextRef);
            CGContextDrawPath(contextRef, kCGPathStroke);
        }
  
        
    }];
    [super drawRect:rect];
}

@end
