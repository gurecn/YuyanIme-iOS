//
//  YYIXibView.m
//  Keyboard
//
//

#import "YYIXibView.h"

@interface YYIXibView ()

@end

@implementation YYIXibView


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

- (void)setupUI {

#ifndef TARGET_INTERFACE_BUILDER
    _mainContentView = [[[NSBundle mainBundle] loadNibNamed:NSStringFromClass([self class]) owner:self options:nil] firstObject];
    
    if (_mainContentView) {
        [self addSubview:_mainContentView];
    }
#endif

}

- (void)layoutSubviews {
    [super layoutSubviews];
    _mainContentView.frame = self.bounds;
}

@end




