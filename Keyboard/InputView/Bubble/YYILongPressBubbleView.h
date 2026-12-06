//
//  YYILongPressBubbleView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>

@interface YYILongPressBubbleView : UIView
@property (nonatomic, copy) NSArray *titles;
@property (nonatomic, assign) NSInteger selectedIndex;
- (NSInteger)selectedIndexAtPoint:(CGPoint)point;
@end


