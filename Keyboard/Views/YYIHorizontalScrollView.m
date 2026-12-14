//
//  YYIHorizontalScrollView.m
//  Keyboard
//
//

#import "YYIHorizontalScrollView.h"
#import "YYIHorizontalScrollViewCell.h"
#import "UIColor+YYIColor.h"

@interface YYIHorizontalScrollView ()<UICollectionViewDataSource, UICollectionViewDelegate,UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) UICollectionView *collectionView;
@end

@implementation YYIHorizontalScrollView
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUIs];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self setupUIs];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.collectionView.frame = self.bounds;

}

#pragma mark - delegate
#pragma mark ---UICollectionView
- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return _data.count;
}

- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    YYIHorizontalScrollViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"cell" forIndexPath:indexPath];
    cell.titleLabel.text = _data[indexPath.row];
    cell.backgroundColor = _selectedIndex == indexPath.row
        ? [UIColor yyi_colorWithLightHexString:@"#DBDEE7" darkHexString:@"#48484A"]
        : [UIColor yyi_colorWithLightHexString:@"#EDEEF3" darkHexString:@"#2C2C2E"];
    cell.dividingLine.hidden = indexPath.row == _data.count - 1 || _selectedIndex == indexPath.row;
    if ([_data[indexPath.row] isEqualToString:@"常用"]) {
        cell.iconImageView.image = [[UIImage imageNamed:@"icon_emojibar_recents"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        cell.iconImageView.tintColor = [UIColor yyi_colorWithLightHexString:@"#5D5D5D" darkHexString:@"#A7A7AD"];
        cell.titleLabel.text = @"";
    }else{
        cell.iconImageView.image = nil;
    }
    return cell;
}


- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout*)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    NSString * title = _data[indexPath.row];
    CGSize size = [title boundingRectWithSize:CGSizeMake(LONG_MAX, LONG_MAX) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName:[UIFont fontWithName:@"PingFang-SC-Regular" size:14]} context:nil].size;
    return CGSizeMake(size.width + 32, CGRectGetHeight(collectionView.bounds));
}
- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    _selectedIndex = indexPath.row;
    [collectionView reloadData];
    if ([self.delegate respondsToSelector:@selector(horizontalScrollView:didSelectedAtIndex:)]) {
        [self.delegate horizontalScrollView:self didSelectedAtIndex:indexPath.row];
    }
}
#pragma mark - UIs
- (void)setupUIs {
    [self addSubview:self.collectionView];
    self.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#EDEEF3" darkHexString:@"#2C2C2E"];
    
}

#pragma mark - setter && getter
- (void)setSelectedIndex:(NSInteger)selectedIndex {
    _selectedIndex = selectedIndex;
    [self.collectionView reloadData];
    [self layoutIfNeeded];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSIndexPath * index = [NSIndexPath indexPathForRow:selectedIndex inSection:0];
        [self.collectionView scrollToItemAtIndexPath:index atScrollPosition:UICollectionViewScrollPositionRight animated:NO];
    });
}
- (void)setData:(NSArray<NSString *> *)data {
    _data = [data copy];
    [self.collectionView reloadData];
}

- (UICollectionView *)collectionView {
    if (!_collectionView) {
        UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
        layout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
        layout.minimumLineSpacing = 0;
        layout.minimumInteritemSpacing = 0;
        _collectionView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
        _collectionView.showsHorizontalScrollIndicator = NO;
        _collectionView.dataSource = self;
        _collectionView.delegate = self;
        [_collectionView registerNib:[UINib nibWithNibName:NSStringFromClass([YYIHorizontalScrollViewCell class]) bundle:[NSBundle mainBundle]] forCellWithReuseIdentifier:@"cell"];
        _collectionView.backgroundColor = [UIColor clearColor];
    }
    return _collectionView;
}

@end
