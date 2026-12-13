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
        [self setupDefaults];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        _viewsArray = [NSMutableArray array];
        [self setupDefaults];
    }
    return self;
}

- (void)setupDefaults {
    _rows = 3;
    _columns = 3;
    _itemCount = 9;
    _rowSpace = 6;
    _columnSpace = 5;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateFrame];
}

#pragma mark - UIs
- (void)updateFrame {
    NSInteger rows = MAX(1, self.rows);
    NSInteger columns = MAX(1, self.columns);
    CGFloat itemWidth = (CGRectGetWidth(self.bounds) - (columns - 1) * self.rowSpace) / columns;
    CGFloat itemHeight = (CGRectGetHeight(self.bounds) - (rows - 1) * self.columnSpace) / rows;
    for (NSInteger index = 0; index < _viewsArray.count; index++) {
        UIView *button = _viewsArray[index];
        button.frame = CGRectMake((index % columns) * (itemWidth + self.rowSpace),
                                  (index / columns) * (itemHeight + self.columnSpace),
                                  itemWidth,
                                  itemHeight);
    }
}

#pragma mark - Actions
- (void)reloadData {
    
    [_viewsArray makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [_viewsArray removeAllObjects];

    NSInteger count = self.itemCount > 0 ? self.itemCount : MAX(1, self.rows) * MAX(1, self.columns);
    for (NSInteger index = 0; index < count; index++) {

        UIView *view = [self.delegate nineGridView:self itemAtIndex:index];
        if (view == nil) {
            view = [UIView new];
        }
        [self addSubview:view];
        [_viewsArray addObject:view];
    }
    [self setNeedsLayout];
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

