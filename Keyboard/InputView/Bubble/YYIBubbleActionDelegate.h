//
//  YYIBubbleActionDelegate.h
//  YYIKeyboard
//
//


#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger,YYIBubbleType) {
    YYIBubbleTypeTap,
    YYIBubbleTypeSwipeUp
};


@protocol YYIBubbleActionDelegate <NSObject>

@property (nonatomic, assign, readonly) NSInteger selectedIndex;
- (UIView *)showBubbleWithContent:(NSArray <NSString *> *)content fromSourceView:(__kindof UIView *)sourceView type:(YYIBubbleType)type;
- (UIView *)showLongpressBubbleWithContent:(NSArray<NSString *> *)content fromSourceView:(UIView *)sourceView index:(NSInteger)index;

- (NSInteger)bubbleViewSelectAtPotion:(CGPoint)point fromSourceView:(UIView *)sourceView;
- (void)hideBubble;
@end
