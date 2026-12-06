//
//  YYINineGridView.m
//  Keyboard
//
//

#import "YYINineGridView.h"
#import "YYIKeyButton.h"

@interface YYINineGridView (){
    NSMutableArray <UIView *> *_viewsArray;
    id<YYINineGridViewDelegate> __weak _delegate;
}

@end


@implementation YYINineGridView
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _viewsArray = [NSMutableArray array];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        _viewsArray = [NSMutableArray array];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateFrame];
}

#pragma mark - UIs
- (void)updateFrame {
    CGFloat rowSpace = 6;
    CGFloat columnSpace = 5;
    CGFloat itemWidth = (CGRectGetWidth(self.bounds) - 2 * rowSpace)/3;
    CGFloat itemHeight = (CGRectGetHeight(self.bounds) - 2 * columnSpace)/3;
    for (NSInteger index = 0; index < 9; index++) {
        if (index < _viewsArray.count) {
            UIView *button = _viewsArray[index];
            button.frame = CGRectMake((index % 3) * (itemWidth + rowSpace), (index / 3) * (itemHeight + columnSpace), itemWidth, itemHeight);
        }
    }
}

#pragma mark - Actions
- (void)reloadData {
    
    [_viewsArray makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [_viewsArray removeAllObjects];
    for (NSInteger index = 0; index < 9; index++) {

        UIView *view = [self.delegate nineGridView:self itemAtIndex:index];
        if (view == nil) {
            view = [UIView new];
        }
        [self addSubview:view];
        [_viewsArray addObject:view];
    }
}

#pragma mark - setter && getter
- (void)setDelegate:(id<YYINineGridViewDelegate>)delegate {
    if (_delegate == delegate) {
        return;
    }
    _delegate = delegate;
    [self reloadData];
}

@end

