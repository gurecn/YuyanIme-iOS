//
//  YYINineGridView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>
@class YYISymbolsModel;
@class YYINineGridView;

@protocol YYINineGridViewDelegate <NSObject>

- (__kindof UIView *)nineGridView:(YYINineGridView *)nineGridView itemAtIndex:(NSInteger)index;

@end

@interface YYINineGridView : UIView
@property (nonatomic, weak) id<YYINineGridViewDelegate> delegate;
@property (nonatomic, copy) NSArray <YYISymbolsModel *>*data;
@property (nonatomic, assign) NSInteger fontSize;

- (void)reloadData;
@end

