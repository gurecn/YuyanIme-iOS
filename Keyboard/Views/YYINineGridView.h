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

/// 行数，默认 3（如乱序17为 3 行 6 列）
@property (nonatomic, assign) NSInteger rows;
/// 列数，默认 3
@property (nonatomic, assign) NSInteger columns;
/// 按键数量，默认 rows * columns
@property (nonatomic, assign) NSInteger itemCount;
/// 横向间距，默认 6
@property (nonatomic, assign) CGFloat rowSpace;
/// 纵向间距，默认 5
@property (nonatomic, assign) CGFloat columnSpace;

- (void)reloadData;
@end

