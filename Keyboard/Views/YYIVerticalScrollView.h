//
//  YYIVerticalScrollView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>


@class YYIVerticalScrollView;


@protocol YYIVerticalScrollViewDelegate <NSObject>

- (void)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView didSelectedAtIndex:(NSInteger)index;

- (NSString *)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView textAtIndex:(NSInteger)index;

- (NSInteger)verticalScrollViewNumerOfItem:(YYIVerticalScrollView *)verticalScrollView;

@optional
- (BOOL)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath;

@end

@interface YYIVerticalScrollView : UIView
@property (nonatomic, assign) CGFloat rowHeight;
@property (nonatomic, assign) BOOL isPinyin;
@property (nonatomic, copy) NSArray <NSString *> *data;
@property (nonatomic, weak) id<YYIVerticalScrollViewDelegate> delegate;
@property (nonatomic, strong) UIColor *separatorColor;
@property (nonatomic, assign) UIEdgeInsets separatorInset;
@property (nonatomic, assign) float fontSize;
- (void)reloadData;

@end


