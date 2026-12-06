//
//  YYIHorizontalLayoutView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>


@class YYIDividedLayoutView;


@protocol YYIDividedLayoutViewDelegate <NSObject>

@optional

- (__kindof UIView *)dividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView itemViewAtIndex:(NSInteger)index;
- (NSInteger)numberForDividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView;

- (NSArray <NSNumber *>*)itemSizeForDividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView;
@end

typedef NS_ENUM(NSUInteger,YYIDividedLayoutDirection) {
    YYIDividedLayoutDirectionVertical = 0,
    YYIDividedLayoutDirectionHorizontal
};

@interface YYIDividedLayoutView : UIView
@property (nonatomic, assign) CGFloat rowSpace;
@property (nonatomic, copy) NSArray *data;
@property (nonatomic, weak) id<YYIDividedLayoutViewDelegate> delegate;
@property (nonatomic, assign) YYIDividedLayoutDirection direction;
- (UIButton *)buttonWithIndex:(NSInteger)index;

- (void)reloadData;
@end

