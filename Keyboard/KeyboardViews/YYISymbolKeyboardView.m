//
//  YYISymbolKeyboardView.m
//  Keyboard
//
//

#import "YYISymbolKeyboardView.h"
#import "YYIDividedLayoutView.h"
#import "YYIHorizontalScrollView.h"
#import "YYISymbolManager.h"
#import "UIColor+YYIColor.h"
#import "YYICandidateCollectionViewLayout.h"
#import "UIColor+YYIColorStandard.h"
#import "YYISymbolKeyboardCell.h"
#import "YYITimerManager.h"
#import "YYIKeyboardFeedbackManager.h"
#import "YYIInputView.h"


@interface YYISymbolKeyboardButton : UIButton

@property (nonatomic, assign) YYIKeySoundEffect soundEffect;

@end

@implementation YYISymbolKeyboardButton

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesBegan:touches withEvent:event];
    [[NSNotificationCenter defaultCenter] postNotificationName:YYIKeyboardKeyTouchBeganNotification object:nil];
    [[YYIKeyboardFeedbackManager share] playEffect:self.soundEffect];
}

@end

@interface YYISymbolKeyboardView ()<UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout, YYIHorizontalScrollViewDelegate, YYIDividedLayoutViewDelegate> {
    NSArray <YYISpecialSymbolTypeModel *> *_dataArray;
    NSInteger _selectedIndex;
    YYICandidateCollectionViewLayout *_collectionViewLayout;
    BOOL _isLock;
}
@property (nonatomic, strong) NSMutableArray <NSNumber *> *itemWidths;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) YYIHorizontalScrollView *bottomView;
@property (nonatomic, strong) YYIDividedLayoutView *rightView;
@end
static NSString *kSymbolKeyboardReuseIdentifier = @"kSymbolKeyboardReuseIdentifier";
static NSString *kSymbolKeyboardDeleteTimer = @"kSymbolKeyboardDeleteTimer";
static NSString *kSymbolKeyboardHistory = @"kSymbolKeyboardHistory";
static CGFloat kCellTitleFont = 20;
@implementation YYISymbolKeyboardView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self initData];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self initData];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateFrame];
}


#pragma mark - Data
- (void)initData {
    _selectedIndex = 0;
    
    _dataArray = [YYISymbolManager getSpecificSymbol];
    
    
    [self reloadHistory];
    NSMutableArray *titles = [NSMutableArray array];
    for (YYISpecialSymbolTypeModel *model in _dataArray) {
        [titles addObject:model.type ? : @""];
    }
    self.bottomView.data = titles;
    
    
    _itemWidths = [NSMutableArray array];
    for (NSString *word in _dataArray[_selectedIndex].symbolArrays) {
        CGFloat width = [self widthWithText:word maxSize:CGSizeMake(MAXFLOAT, CGRectGetHeight(self.bounds)) font:[UIFont systemFontOfSize:kCellTitleFont]] + 26;
        [_itemWidths addObject:@(width)];
    }

    [self setupUI];
    
    self.bottomView.selectedIndex = _selectedIndex;

}
- (void)reloadHistory {
    NSMutableArray *history = [[[NSUserDefaults standardUserDefaults] arrayForKey:kSymbolKeyboardHistory] mutableCopy];
    if (!history) {
        history = [_dataArray.firstObject.symbolArrays mutableCopy];
    } else {
        if (history.count > 30) {
            _dataArray.firstObject.symbolArrays = [history subarrayWithRange:NSMakeRange(0, 30)];
        } else {
            _dataArray.firstObject.symbolArrays = history;
        }
    }
}
#pragma mark - UIs
- (void)setupUI {
    self.backgroundColor = [UIColor clearColor];
    self.collectionView.backgroundColor = [UIColor clearColor];
    [self addSubview:self.collectionView];
    [self addSubview:self.bottomView];
    [self addSubview:self.rightView];

}

- (void)updateFrame {
    CGFloat itemWidth = (CGRectGetWidth(self.bounds) - 2)/5;
    CGFloat bottomHeight = (CGRectGetHeight(self.bounds) - 2 )/5;
    self.collectionView.frame = CGRectMake(0, 0.5, CGRectGetWidth(self.bounds) - itemWidth, CGRectGetHeight(self.bounds) - bottomHeight - 1);
    self.bottomView.frame = CGRectMake(0, CGRectGetHeight(self.bounds) - bottomHeight, CGRectGetWidth(self.bounds) - itemWidth, bottomHeight);
    self.rightView.frame = CGRectMake(CGRectGetWidth(self.bounds) - itemWidth, 0.5, itemWidth, CGRectGetHeight(self.bounds) - 1);
    [self.collectionView reloadData];
    [self updatePageButton];

}
#pragma mark - Actions

- (void)prePage {

    // 不相等，意味着正在滚动，则直接到目标位置
    CGFloat height = CGRectGetHeight(self.collectionView.bounds);
    CGFloat targetY;
    if (!CGPointEqualToPoint(self.collectionView.contentOffset, _collectionViewLayout.proposedContentOffset)) {
        targetY = _collectionViewLayout.proposedContentOffset.y;
    } else {
        targetY = _collectionView.contentOffset.y;
    }
    _collectionViewLayout.proposedContentOffset = CGPointMake(0, MAX(targetY - height, 0));
    [self.collectionView setContentOffset:_collectionViewLayout.proposedContentOffset animated:YES];

}

- (void)nextPage {

    CGFloat height = CGRectGetHeight(self.collectionView.bounds);
    CGFloat targetY;
    if (!CGPointEqualToPoint(self.collectionView.contentOffset, _collectionViewLayout.proposedContentOffset)) {
        targetY = _collectionViewLayout.proposedContentOffset.y;
    } else {
        targetY = _collectionView.contentOffset.y;
    }
    
    _collectionViewLayout.proposedContentOffset = CGPointMake(0, MAX(0, MIN(targetY + height, _collectionView.contentSize.height - height)));
    [self.collectionView setContentOffset:_collectionViewLayout.proposedContentOffset animated:YES];

}

- (void)updatePageButton {
    [_rightView buttonWithIndex:2].enabled = fabs(_collectionView.contentOffset.y + CGRectGetHeight(_collectionView.bounds) - _collectionView.contentSize.height) > 1;
    [_rightView buttonWithIndex:1].enabled = _collectionView.contentOffset.y != 0;
}
- (void)back {
    if ([self.delegate respondsToSelector:@selector(keyboardView:shouldDoAction:)]) {
        [self.delegate keyboardView:self shouldDoAction:YYIKeyActionBack];
    }
}

- (void)deleteBack {
    [self.delegate keyboardView:self shouldDoAction:YYIKeyActionDelete];
}
- (void)lockOrUnlock:(UIButton *)button {
    _isLock = !_isLock;
    UIImage *image = [UIImage imageNamed:_isLock ? @"icon_symbol_lock" : @"yyi_unlock"];
    [button setImage:[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
}

- (void)handleLongDelete:(UILongPressGestureRecognizer *)longPress {
    switch (longPress.state) {
        case UIGestureRecognizerStateBegan: {
            if ([longPress.view isKindOfClass:[UIButton class]]) {
                [(UIButton *)longPress.view  setHighlighted:YES];
            }
            
            [[YYITimerManager sharedInstance] scheduledTimerWithName:kSymbolKeyboardDeleteTimer timeInterval:0.05 queue:dispatch_get_main_queue() repeats:YES action:^{
                [self.delegate keyboardView:self shouldDoAction:YYIKeyActionDelete];
            }];
        }
        case UIGestureRecognizerStateChanged:
            break;

        default:
            [[YYITimerManager sharedInstance] cancelTimerWithName:kSymbolKeyboardDeleteTimer];
            if ([longPress.view isKindOfClass:[UIButton class]]) {
                [(UIButton *)longPress.view  setHighlighted:NO];
            }
            break;
    }
}
- (void)saveHistory:(NSString *)symbol {
    NSMutableArray *history = [_dataArray.firstObject.symbolArrays mutableCopy];
    if ([history containsObject:symbol]) {
        [history removeObject:symbol];
    }
    [history insertObject:symbol atIndex:0];
    _dataArray.firstObject.symbolArrays = history;
    [[NSUserDefaults standardUserDefaults] setObject:history forKey:kSymbolKeyboardHistory];
}
#pragma mark - delegate
#pragma mark ---UICollectionView
- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    YYISymbolKeyboardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kSymbolKeyboardReuseIdentifier forIndexPath:indexPath];
    cell.titleLabel.text = _dataArray[_selectedIndex].symbolArrays[indexPath.row];
    cell.titleLabel.font = [UIFont fontWithName:@"PingFangSC-Regular" size:kCellTitleFont];
    cell.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#2C2C2E"];
    cell.titleLabel.textColor = [UIColor yyi_textColor];
    return cell;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return _dataArray[_selectedIndex].symbolArrays.count;
}

- (void)collectionView:(UICollectionView *)collectionView didHighlightItemAtIndexPath:(NSIndexPath *)indexPath {
    [[YYIKeyboardFeedbackManager share] play];
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSString *symbol = _dataArray[_selectedIndex].symbolArrays[indexPath.row];
    
    [self.delegate keyboardView:self confirmText:symbol];
    
    [self saveHistory:symbol];
    if (!_isLock) {
        [self back];
    }
}



- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat width = [_itemWidths[indexPath.row] floatValue];
    CGFloat height = MAX(0, (CGRectGetHeight(collectionView.frame) - 1.5)/4.0);
    return CGSizeMake(width, height);
}
- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    [self updatePageButton];
}
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView {
    [self updatePageButton];
}
#pragma mark ---YYIHorizontalScrollViewDelegate

- (void)horizontalScrollView:(YYIHorizontalScrollView *)horizontalScrollView didSelectedAtIndex:(NSInteger)index {
    _selectedIndex = index;
    if (index == 0) {
        [self reloadHistory];
    }
    

    _itemWidths = [NSMutableArray array];
    for (NSString *word in _dataArray[_selectedIndex].symbolArrays) {
        CGFloat width = [self widthWithText:word maxSize:CGSizeMake(MAXFLOAT, CGRectGetHeight(self.bounds)) font:[UIFont systemFontOfSize:kCellTitleFont]] + 26;
        [_itemWidths addObject:@(width)];
    }
    
    [self.collectionView reloadData];
    [self.collectionView setContentOffset:CGPointZero animated:NO];
    [self updatePageButton];
}

#pragma mark ---YYIDividedLayoutViewDelegate

- (NSInteger)numberForDividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView {
    return 5;
}

- (UIView *)dividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView itemViewAtIndex:(NSInteger)index {
    YYISymbolKeyboardButton *button = [YYISymbolKeyboardButton buttonWithType:UIButtonTypeCustom];
    button.backgroundColor = [UIColor yyi_grayColor];
    button.tintColor = [UIColor yyi_textColor];
    switch (index) {
        case 0:
            button.soundEffect = YYIKeySoundEffectDelete;
            [button setImage:[[UIImage imageNamed:@"sdk_skb_key_delete_icon"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
            [button addTarget:self action:@selector(deleteBack) forControlEvents:UIControlEventTouchUpInside];
            [button addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongDelete:)]];
            break;
        case 1:
            [button setImage:[[UIImage imageNamed:@"ic_menu_arrow_up"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
            [button addTarget:self action:@selector(prePage) forControlEvents:UIControlEventTouchUpInside];
            break;
        case 2:
            [button setImage:[[UIImage imageNamed:@"ic_menu_arrow_down"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
            [button addTarget:self action:@selector(nextPage) forControlEvents:UIControlEventTouchUpInside];
            break;
        case 3:
            [button setImage:[[UIImage imageNamed:@"yyi_unlock"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
            [button addTarget:self action:@selector(lockOrUnlock:) forControlEvents:UIControlEventTouchUpInside];
            break;
        case 4:
            [button setTitleColor:[UIColor blue_1] forState:UIControlStateNormal];
            button.titleLabel.font = [UIFont systemFontOfSize:14];
            [button setTitle:@"返回" forState:UIControlStateNormal];
            [button addTarget:self action:@selector(back) forControlEvents:UIControlEventTouchUpInside];
            break;
        default:
            break;
    }
    button.tag = index;
    return button;

}

#pragma mark - setter && getter
- (UICollectionView *)collectionView {
    if (!_collectionView) {
        _collectionViewLayout = [[YYICandidateCollectionViewLayout alloc] init];
        
        _collectionView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:_collectionViewLayout];
        _collectionView.delegate = self;
        _collectionView.dataSource = self;
        [_collectionView registerNib:[UINib nibWithNibName:@"YYISymbolKeyboardCell" bundle:[NSBundle bundleForClass:[self class]]] forCellWithReuseIdentifier:kSymbolKeyboardReuseIdentifier];

    }
    return _collectionView;
}

- (YYIHorizontalScrollView *)bottomView {
    if (!_bottomView) {
        _bottomView = [[YYIHorizontalScrollView alloc] init];
        _bottomView.delegate = self;
    }
    return _bottomView;
}

- (YYIDividedLayoutView *)rightView {
    if (!_rightView) {
        _rightView = [[YYIDividedLayoutView alloc] init];
        _rightView.rowSpace = 0.5;
        _rightView.direction = YYIDividedLayoutDirectionVertical;
        _rightView.delegate = self;
    }
    return _rightView;
}

#pragma mark - Helper
- (CGFloat)widthWithText:(NSString *)text maxSize:(CGSize)maxSize font:(UIFont *)font {
    NSMutableDictionary *attrs = [NSMutableDictionary dictionary];
    [attrs setValue:font forKey:NSFontAttributeName];
    CGSize size = [text boundingRectWithSize:maxSize options:NSStringDrawingUsesLineFragmentOrigin attributes:attrs context:nil].size;
    return size.width;
}
@end

