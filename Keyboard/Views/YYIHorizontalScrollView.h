//
//  YYIHorizontalScrollView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>
@class YYIHorizontalScrollView;

@protocol YYIHorizontalScrollViewDelegate <NSObject>

- (void)horizontalScrollView:(YYIHorizontalScrollView *)horizontalScrollView didSelectedAtIndex:(NSInteger)index;

@end

@interface YYIHorizontalScrollView : UIView
@property (nonatomic, copy) NSArray<NSString *> *data;
@property (nonatomic, weak) id<YYIHorizontalScrollViewDelegate>delegate;
@property (nonatomic, assign) NSInteger selectedIndex;
@end

