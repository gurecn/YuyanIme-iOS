//
//  YYIProposedAligmentFlowLayout.m
//  Keyboard
//

#import "YYIProposedAligmentFlowLayout.h"

@implementation YYIProposedAligmentFlowLayout

- (CGPoint)targetContentOffsetForProposedContentOffset:(CGPoint)proposedContentOffset withScrollingVelocity:(CGPoint)velocity {
    BOOL horizontal = self.scrollDirection == UICollectionViewScrollDirectionHorizontal;
    CGSize size = self.collectionView.frame.size;
    CGRect rect = CGRectMake(proposedContentOffset.x, proposedContentOffset.y, size.width, size.height);
    CGFloat viewport = horizontal ? size.width : size.height;
    CGFloat contentSize = horizontal ? self.collectionView.contentSize.width : self.collectionView.contentSize.height;
    CGFloat proposedOrigin = horizontal ? proposedContentOffset.x : proposedContentOffset.y;

    // 取可视 cell 中最靠前的一条
    CGFloat head = MAXFLOAT;
    for (UICollectionViewLayoutAttributes *attrs in [self layoutAttributesForElementsInRect:rect]) {
        if (CGRectContainsPoint(rect, attrs.center)) {
            head = MIN(head, horizontal ? CGRectGetMinX(attrs.frame) : CGRectGetMinY(attrs.frame));
        }
    }

    // 快滚到底了就停在最后一条，否则按最靠前的一条对齐
    CGFloat aligned = proposedOrigin + viewport >= contentSize ? contentSize - viewport : head;
    _proposedContentOffset = horizontal ? CGPointMake(aligned, proposedContentOffset.y)
                                        : CGPointMake(proposedContentOffset.x, aligned);
    return _proposedContentOffset;
}

@end
