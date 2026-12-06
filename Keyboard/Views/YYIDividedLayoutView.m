//
//  YYIHorizontalLayoutView.m
//  Keyboard
//
//

#import "YYIDividedLayoutView.h"
#import "YYIKeyButton.h"

#import "YYISymbolsModel.h"
@interface YYIDividedLayoutView (){
    NSMutableArray <UIView *> *_viewsArray;

    id<YYIDividedLayoutViewDelegate> __weak _delegate;
}

@end

@implementation YYIDividedLayoutView
- (instancetype)init {
    self = [super init];
    if (self) {
        _rowSpace = 4;
        _viewsArray = [NSMutableArray array];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        _rowSpace = 4;
        _viewsArray = [NSMutableArray array];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateFrame];
}

#pragma mark - UIs
- (void)reloadData {
    [_viewsArray makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [_viewsArray removeAllObjects];
    NSInteger number = [self.delegate numberForDividedLayoutView:self];
    for (NSInteger index = 0; index < number; index++) {
        UIView *view = [self.delegate dividedLayoutView:self itemViewAtIndex:index];
        [self addSubview:view];
        [_viewsArray addObject:view];
    }
}

- (void)updateFrame {
    if (_viewsArray.count == 0) {
        return;
    }

    if (_direction == YYIDividedLayoutDirectionVertical) {
        if ([self.delegate respondsToSelector:@selector(itemSizeForDividedLayoutView:)]) {
            NSArray *value = [self.delegate itemSizeForDividedLayoutView:self];
            CGFloat y = 0;
            if (value.count > 0) {
                CGFloat totoalHeight = (CGRectGetHeight(self.bounds) - (_viewsArray.count - 1) * _rowSpace);
                for (NSInteger index = 0; index < _viewsArray.count; index++) {
                    CGFloat itemHeight = totoalHeight * [value[index] doubleValue];
                    UIView *view = _viewsArray[index];
                    view.frame = CGRectMake(0, y, CGRectGetWidth(self.bounds), itemHeight);
                    y = itemHeight + _rowSpace;
                }
                return;
            }
        }
        CGFloat itemHeight = (CGRectGetHeight(self.bounds) - (_viewsArray.count - 1) * _rowSpace)/_viewsArray.count;
        for (NSInteger index = 0; index < _viewsArray.count; index++) {
            UIView *view = _viewsArray[index];
            view.frame = CGRectMake(0, (itemHeight + _rowSpace) * index, CGRectGetWidth(self.bounds), itemHeight);
        }

    } else {
        if ([self.delegate respondsToSelector:@selector(itemSizeForDividedLayoutView:)]) {
            NSArray *value = [self.delegate itemSizeForDividedLayoutView:self];
            if (value.count > 0) {
                CGFloat totoalWidth = (CGRectGetWidth(self.bounds) - (_viewsArray.count - 1) * _rowSpace);
                CGFloat x = 0;
                for (NSInteger index = 0; index < _viewsArray.count; index++) {
                    CGFloat itemWidth = totoalWidth * [value[index] doubleValue];
                    UIView *view = _viewsArray[index];
                    view.frame = CGRectMake(x, 0, itemWidth, CGRectGetHeight(self.bounds));
                    x = x + itemWidth + _rowSpace;
                }
                return;
            }
        }

        CGFloat itemWidth = (CGRectGetWidth(self.bounds) - (_viewsArray.count - 1) * _rowSpace)/_viewsArray.count;
        for (NSInteger index = 0; index < _viewsArray.count; index++) {
            UIView *view = _viewsArray[index];
            view.frame = CGRectMake( (itemWidth + _rowSpace) * index, 0, itemWidth, CGRectGetHeight(self.bounds));
        }

    }

}

#pragma mark - Actions
- (void)handleKeyButtonClick:(YYIKeyButton *)keyButton {
   
}

- (UIView *)buttonWithIndex:(NSInteger)index {
    if (index < _viewsArray.count) {
        return _viewsArray[index];
    }
    return nil;
}

#pragma mark - setter && getter

- (void)setData:(NSArray *)data {
    _data = [data copy];
    [self reloadData];
}

- (void)setDelegate:(id<YYIDividedLayoutViewDelegate>)delegate {
    if (_delegate == delegate) {
        return;
    }
    _delegate = delegate;
    [self reloadData];
}

@end






