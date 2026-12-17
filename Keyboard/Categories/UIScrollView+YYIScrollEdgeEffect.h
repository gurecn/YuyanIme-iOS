//
//  UIScrollView+YYIScrollEdgeEffect.h
//  Keyboard
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIScrollView (YYIScrollEdgeEffect)

/// iOS 26 起 Liquid Glass 会给滚动视图叠加上下左右滚动边缘效果，
/// 键盘候选词、拼音会因此发虚，且横向列表左边缘效果会影响首个候选的点击；
/// 键盘内容需要保持清晰和完整可点，这里关闭四边边缘效果。
- (void)yyi_disableScrollEdgeEffect;

@end

@interface UIView (YYIScrollEdgeEffect)

/// 关闭自身及所有子视图（UIScrollView）的四边滚动边缘效果
- (void)yyi_disableScrollEdgeEffectsRecursively;

@end

NS_ASSUME_NONNULL_END
