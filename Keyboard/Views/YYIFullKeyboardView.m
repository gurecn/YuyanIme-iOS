//
//  YYIFullKeyboardView.m
//  Keyboard
//
//

#import "YYIFullKeyboardView.h"

@interface YYIFullKeyboardView (){
    NSArray *_lastRowMultiples;
    NSArray *_layoutCount;
    id<YYIFullKeyboardViewDelegate> __weak _delegate;
    NSMutableArray *_layoutViews;
    
    Class _buttonClass;
}


@end

@implementation YYIFullKeyboardView

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self initData];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self initData];
    }
    return self;
}

- (void)initData {
    _lastRowMultiples = @[@1.3, @1.3, @1.0, @2.3, @1.0, @1.3, @1.8];
    _layoutCount = @[@10, @9, @9, @7];
    _layoutViews = [NSMutableArray array];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateFrame];
}

- (void)updateFrame {

    if (_layoutViews.count == 0) {
        return;
    }
    CGFloat verticalPadding = 6;
    CGFloat horizontalPadding = 4;
    CGFloat rowSpace = 10;
    CGFloat kButtonSpace = 5;

    NSUInteger kMaxCoutForRow = 10;

    // 按钮宽度
    CGFloat itemWidth = (CGRectGetWidth(self.bounds) - kButtonSpace * (kMaxCoutForRow - 1) - horizontalPadding * 2)/kMaxCoutForRow;
    // 按钮高度
    CGFloat itemHeight = (CGRectGetHeight(self.bounds) - 3 * rowSpace - verticalPadding * 2)/4;
    CGFloat y = verticalPadding;
    
    // 第一行
    for (NSInteger index = 0; index < 10; index++) {
        CGFloat x = horizontalPadding + index * (itemWidth + kButtonSpace);
        if (index < _layoutViews.count) {
            UIView *view = _layoutViews[index];
            view.frame = CGRectMake(x, y, itemWidth, itemHeight);
        }
    }

    // 第二行
    y = verticalPadding + itemHeight + rowSpace;
    for (NSInteger index = 0; index < 9; index++) {
        CGFloat x = itemWidth / 2.0 + horizontalPadding + index * (itemWidth + kButtonSpace);
        NSInteger viewIndex = index + 10;
        if (viewIndex < _layoutViews.count) {
            UIView *view = _layoutViews[viewIndex];
            view.frame = CGRectMake(x, y, itemWidth, itemHeight);
        }
    }

    // 第三行
    y = verticalPadding + (itemHeight + rowSpace) * 2;
    CGFloat sideItemWidth = (CGRectGetWidth(self.bounds) - kButtonSpace * 6 - horizontalPadding * 2)/kMaxCoutForRow * 1.3;
    for (NSInteger index = 0; index < 9; index++) {
        NSInteger viewIndex = index + 19;
        if (viewIndex < _layoutViews.count) {
            UIView *view = _layoutViews[viewIndex];
            if (index == 0) {
                view.frame = CGRectMake(horizontalPadding, y, sideItemWidth, itemHeight);
            } else if (index == 8) {
                view.frame = CGRectMake(CGRectGetWidth(self.bounds) - sideItemWidth - horizontalPadding, y, sideItemWidth, itemHeight);
            } else {
                CGFloat x = (itemWidth * 3 + kButtonSpace * 2) / 2 + horizontalPadding + (index - 1) * (itemWidth + kButtonSpace);
                view.frame = CGRectMake(x, y, itemWidth, itemHeight);
            }
        }
    }

    // 第四行
    CGFloat x = horizontalPadding;
    y = verticalPadding + (itemHeight + rowSpace) * 3;
    itemWidth = (CGRectGetWidth(self.bounds) - kButtonSpace * 6 - horizontalPadding * 2)/kMaxCoutForRow;
    for (NSInteger index = 0; index < 7; index++) {
        NSInteger viewIndex = index + 28;
        if (viewIndex < _layoutViews.count) {
            UIView *view = _layoutViews[viewIndex];
            view.frame = CGRectMake(x, y, itemWidth * [_lastRowMultiples[index] doubleValue], itemHeight);
            x = CGRectGetMaxX(view.frame) + kButtonSpace;
        }
    }
}
- (void)reloadData {
    if (_buttonClass == nil) {
        return;
    }
    NSInteger viewIndex = 0;
    for (NSInteger section = 0; section < _layoutCount.count; section ++) {
        NSInteger rowCount = [_layoutCount[section] intValue];
        for (NSInteger row = 0; row < rowCount; row ++) {
            if (viewIndex < _layoutViews.count) {
                [self.delegate fullKeyboardView:self updateView:_layoutViews[viewIndex] atIndexPath:[NSIndexPath indexPathForRow:row inSection:section]];
                viewIndex ++;
            }
        }
    }
 
}

- (void)registerButton:(Class)buttonClass {
    if (buttonClass == nil) {
        return;
    }
    if (buttonClass && _buttonClass && [NSStringFromClass(buttonClass) isEqualToString:NSStringFromClass(_buttonClass)]) {
        return;
    }
    _buttonClass = buttonClass;
    for (NSInteger section = 0; section < _layoutCount.count; section ++) {
        NSInteger rowCount = [_layoutCount[section] intValue];
        for (NSInteger row = 0; row < rowCount; row ++) {
            UIView *view;
            if ([_buttonClass isSubclassOfClass:[UIView class]]) {
                view = [_buttonClass new];
            } else {
                view = [UIView new];
            }
            [_layoutViews addObject:view];
            [self addSubview:view];
        }
    }
    
    if (_delegate) {
        [self reloadData];
    }
    
}
#pragma mark - setter && getter
- (void)setDelegate:(id<YYIFullKeyboardViewDelegate>)delegate {
    if (_delegate == delegate) {
        return;
    }
    _delegate = delegate;
    [self reloadData];
}
@end
