//
//  YYICandidateCollectionViewLayout.m
//  Keyboard
//
//

#import "YYICandidateCollectionViewLayout.h"

static const CGFloat kLineWidth = 0.5;
static const NSUInteger kColumnCount = 4;

@interface YYICandidateCollectionViewLayout (){
    CGFloat _itemWidth;
    CGFloat _totalHeight;
}

@property (strong, nonatomic) NSMutableArray *cellLayoutInfo;

@end

@implementation YYICandidateCollectionViewLayout

- (void)prepareLayout {
    [super prepareLayout];
    _cellLayoutInfo = [NSMutableArray array];
    _itemWidth = (CGRectGetWidth(self.collectionView.frame) - kLineWidth * (kColumnCount - 1)) / kColumnCount;
    NSInteger numberOfSections = [self.collectionView numberOfSections];
    for (NSInteger index = 0; index < numberOfSections; index++) {
        [self recalculateAtSection:index];
    }
    [self invalidateLayout];
}

- (void)recalculateAtSection:(NSInteger)section {
    NSInteger itemCount = [self.collectionView numberOfItemsInSection:section];
    CGFloat totalWidth = 0;
    NSMutableArray *itemForRow = [NSMutableArray array];

    CGFloat minY = 0;


    for (NSInteger index = 0; index < itemCount; index++) {
        NSIndexPath *indexPath = [NSIndexPath indexPathForItem:index inSection:section];
        // 取出原布局信息
        UICollectionViewLayoutAttributes *attribute = [self layoutAttributesForItemAtIndexPath:indexPath];

        // 获取item宽度
        CGFloat itemWidth = CGRectGetWidth(attribute.frame);
        if (itemWidth <= _itemWidth) {
            itemWidth = _itemWidth;
        } else if (itemWidth <= 2 * _itemWidth) {
            itemWidth = 2 * _itemWidth;
        } else {
            itemWidth = CGRectGetWidth(self.collectionView.bounds);
        }
        // 不能确定x的值，因为不知道每行有多少个，就不能确定有几个分割线，也就不能确定每个的最终宽度是否需要加一
        attribute.frame = CGRectMake(0, 0, itemWidth, CGRectGetHeight(attribute.frame));

        if (totalWidth + itemWidth <= CGRectGetWidth(self.collectionView.frame)) {
            // 如果加上 item 宽度不大于 collectionView 的宽度，则加入该行
            [itemForRow addObject:attribute];
            totalWidth = totalWidth + itemWidth + kLineWidth;
        } else {
            // 如果加上 item 宽度大于 collectionView 的宽度
            //
            // 更新当前行的信息
            if (itemForRow.count == 3) {
                // 如果是三个，则将最后一个移动到下一行
                UICollectionViewLayoutAttributes *lastAttribute = [itemForRow lastObject];
                [itemForRow removeLastObject];
                
                // ---- 开始创建新行 -----
                // 更新当前行
                CGFloat rowHeight = [self update:itemForRow minY:minY];
                // 清空当前行信息
                [itemForRow removeAllObjects];
                totalWidth = 0;
                // 计算下一行开始的Y坐标
                minY = minY + rowHeight + kLineWidth;
                // 将刚移除的最后一个添加都下一行
                [itemForRow addObject:lastAttribute];
                totalWidth = totalWidth + CGRectGetWidth(lastAttribute.frame) + kLineWidth;
                // ---- 结束创建新行 -----
                
                // 当前行移除的 加上 将要添加的 判断能否加进去
                if (totalWidth + itemWidth <= CGRectGetWidth(self.collectionView.frame)) {
                    // 将当前数据添加到下一行
                    [itemForRow addObject:attribute];
                    totalWidth = totalWidth + itemWidth + kLineWidth;
                } else {
                    // ---- 开始创建新行 -----
                    // 更新当前行
                    CGFloat rowHeight = [self update:itemForRow minY:minY];
                    // 清空当前行信息
                    [itemForRow removeAllObjects];
                    totalWidth = 0;
                    // 计算下一行开始的Y坐标
                    minY = minY + rowHeight + kLineWidth;
                    // 将当前数据添加到下一行
                    [itemForRow addObject:attribute];
                    totalWidth = totalWidth + itemWidth + kLineWidth;
                    // ---- 结束创建新行 -----
                }
                
            } else {
                
                // ---- 开始创建新行 -----
                // 更新当前行
                CGFloat rowHeight = [self update:itemForRow minY:minY];
                // 清空当前行信息
                [itemForRow removeAllObjects];
                totalWidth = 0;
                // 计算下一行开始的Y坐标
                minY = minY + rowHeight + kLineWidth;
                // 将当前数据添加到下一行
                [itemForRow addObject:attribute];
                totalWidth = totalWidth + itemWidth + kLineWidth;
                // ---- 结束创建新行 -----
            }
        }

        // 如果是最后一个，结束计算
        if (index == itemCount - 1) {
            if (itemForRow.count == 3) {
                // 如果是三个，则将最后一个移动到下一行
                UICollectionViewLayoutAttributes *lastAttribute = [itemForRow lastObject];
                [itemForRow removeLastObject];
                
                // ---- 开始创建新行 -----
                // 更新当前行
                CGFloat rowHeight = [self update:itemForRow minY:minY];
                // 清空当前行信息
                [itemForRow removeAllObjects];
                totalWidth = 0;
                // 计算下一行开始的Y坐标
                minY = minY + rowHeight + kLineWidth;
                // 将刚移除的最后一个添加都下一行
                [itemForRow addObject:lastAttribute];
                totalWidth = totalWidth + CGRectGetWidth(lastAttribute.frame) + kLineWidth;
                // ---- 结束创建新行 -----
                
                rowHeight = [self update:itemForRow minY:minY];
                _totalHeight = minY + rowHeight;
            } else {
                CGFloat rowHeight = [self update:itemForRow minY:minY];
                _totalHeight = minY + rowHeight;
            }
           
        }
    }
}


- (CGFloat)update:(NSArray *)array minY:(CGFloat)minY {
    if (array.count == 0) {
        return 0;
    }
    // 总间隔
    CGFloat space = (array.count - 1) * kLineWidth;

    // 每一个的实际宽度
    CGFloat itemWidth = (CGRectGetWidth(self.collectionView.frame) - space)/array.count;

    CGFloat minX = 0;
    CGFloat rowHeight = 0;
    for (UICollectionViewLayoutAttributes *attribute in array) {
        attribute.frame = CGRectMake(minX, minY, itemWidth, CGRectGetHeight(attribute.frame));
        minX = CGRectGetMaxX(attribute.frame) + kLineWidth;
        rowHeight = MAX(rowHeight, CGRectGetHeight(attribute.frame));
        [_cellLayoutInfo addObject:attribute];
    }
    return rowHeight;
}

- (NSArray *)layoutAttributesForElementsInRect:(CGRect)rect {
    NSMutableArray *allAttributes = [NSMutableArray array];
    [self.cellLayoutInfo enumerateObjectsUsingBlock:^(UICollectionViewLayoutAttributes *attribute, NSUInteger idx, BOOL * _Nonnull stop) {
        if (CGRectIntersectsRect(rect, attribute.frame)) {
            [allAttributes addObject:attribute];
        }
    }];

    return allAttributes;
}

- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)newBounds {
    return !CGSizeEqualToSize(self.collectionView.bounds.size, newBounds.size);
}

- (CGSize)collectionViewContentSize {
    return CGSizeMake(CGRectGetWidth(self.collectionView.bounds), _totalHeight);
}

@end






