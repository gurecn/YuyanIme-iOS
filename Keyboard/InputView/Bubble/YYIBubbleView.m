//
//  YYIBubbleView.m
//  Keyboard
//
//

#import "YYIBubbleView.h"
#import "YYITapBubbleView.h"
#import "YYILongPressBubbleView.h"
#import "YYISwipeUpBubbleView.h"

@interface YYIBubbleView ()

@property (nonatomic, strong) YYITapBubbleView *tapBubbleView;
@property (nonatomic, strong) YYILongPressBubbleView *longpressBubbleView;
@property (nonatomic, strong) YYISwipeUpBubbleView *swipeUpBubbleView;
@end

@implementation YYIBubbleView
- (void)setupUI {
    [super setupUI];

    [self addSubview:self.tapBubbleView];
    [self addSubview:self.longpressBubbleView];
    [self addSubview:self.swipeUpBubbleView];
}

- (UIView *)showLongpressBubbleWithContent:(NSArray<NSString *> *)content fromSourceView:(UIView *)sourceView index:(NSInteger)index {
    CGRect frame = [sourceView.superview convertRect:sourceView.frame toView:self];
    self.tapBubbleView.hidden = YES;
    self.swipeUpBubbleView.hidden = YES;

    self.longpressBubbleView.hidden = NO;
    self.longpressBubbleView.titles = content;
    CGFloat x = CGRectGetMinX(frame) + (CGRectGetWidth(frame) - CGRectGetWidth(self.longpressBubbleView.bounds))/2.0;
    if (x < 4) {
        x = 4;

    } else if (x > CGRectGetWidth(self.bounds) - 4 -  CGRectGetWidth(self.longpressBubbleView.bounds)) {
        x = CGRectGetWidth(self.bounds) - 4 -  CGRectGetWidth(self.longpressBubbleView.bounds);
    }

    self.longpressBubbleView.selectedIndex = index;
    self.longpressBubbleView.frame = CGRectMake(x, CGRectGetMinY(frame) - 56, CGRectGetWidth(self.longpressBubbleView.bounds), 52);
    return self.longpressBubbleView;
}

- (UIView *)showBubbleWithContent:(NSArray<NSString *> *)content fromSourceView:(UIView *)sourceView type:(YYIBubbleType)type {
    CGRect frame = [sourceView.superview convertRect:sourceView.frame toView:self];
    if (type == YYIBubbleTypeTap) {
        self.tapBubbleView.hidden = NO;
        self.tapBubbleView.frame = CGRectMake(CGRectGetMinX(frame) - 10, CGRectGetMaxY(frame) - 100, CGRectGetWidth(frame) + 20, 100);
        self.tapBubbleView.title = content.firstObject;
        self.longpressBubbleView.hidden = YES;
        self.swipeUpBubbleView.hidden = YES;
        return self.tapBubbleView;
    } else if (type == YYIBubbleTypeSwipeUp) {
        self.swipeUpBubbleView.frame = CGRectMake(CGRectGetMinX(frame) + (CGRectGetWidth(frame) - 60)/2.0, CGRectGetMinY(frame) - 60, 60, 73);
        self.swipeUpBubbleView.title = content.firstObject;

        self.tapBubbleView.hidden = YES;
        self.longpressBubbleView.hidden = YES;
        self.swipeUpBubbleView.hidden = NO;

        return self.swipeUpBubbleView;
    }

    return nil;
}

- (NSInteger)bubbleViewSelectAtPotion:(CGPoint)point fromSourceView:(UIView *)sourceView; {
    CGPoint showPoint = [sourceView convertPoint:point toView:self.longpressBubbleView];
    return [self.longpressBubbleView selectedIndexAtPoint:showPoint];
}
- (void)hideBubble {
    self.longpressBubbleView.hidden = YES;
    self.tapBubbleView.hidden = YES;
    self.swipeUpBubbleView.hidden = YES;
}

#pragma mark - setter && getter

- (YYITapBubbleView *)tapBubbleView {
    if (!_tapBubbleView) {
        _tapBubbleView = [[YYITapBubbleView alloc] init];
        _tapBubbleView.hidden = YES;
    }
    return _tapBubbleView;
}

- (YYILongPressBubbleView *)longpressBubbleView {
    if (!_longpressBubbleView) {
        _longpressBubbleView = [[YYILongPressBubbleView alloc] init];
        _longpressBubbleView.backgroundColor = [UIColor whiteColor];
        _longpressBubbleView.hidden = YES;
    }
    return _longpressBubbleView;
}

- (YYISwipeUpBubbleView *)swipeUpBubbleView {
    if (!_swipeUpBubbleView) {
        _swipeUpBubbleView = [[YYISwipeUpBubbleView alloc] init];
        _swipeUpBubbleView.hidden = YES;
    }
    return _swipeUpBubbleView;
}

- (NSInteger)selectedIndex {
    return self.longpressBubbleView.selectedIndex;
}

@end
