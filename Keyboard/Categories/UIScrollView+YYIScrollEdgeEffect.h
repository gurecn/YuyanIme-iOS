//
//  UIScrollView+YYIScrollEdgeEffect.h
//  Keyboard
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIScrollView (YYIScrollEdgeEffect)

/// iOS 26 起 Liquid Glass 会给键盘顶部的滚动视图叠加滚动边缘模糊，
/// 候选词、拼音会因此发虚；键盘内容需要保持清晰，这里关闭顶部边缘效果。
- (void)yyi_disableTopScrollEdgeEffect;

@end

@interface UIView (YYIScrollEdgeEffect)

/// 关闭自身及所有子视图（UIScrollView）的顶部滚动边缘效果
- (void)yyi_disableTopScrollEdgeEffectsRecursively;

@end

NS_ASSUME_NONNULL_END
