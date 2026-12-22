//
//  YYICandidateWordsExpandView.m
//  Keyboard
//
//

#import "YYICandidateWordsExpandView.h"
#import "YYIVerticalScrollView.h"
#import "YYICandidateWordCell.h"
#import "UIColor+YYIColor.h"
#import "YYISymbolManager.h"
#import "YYICandidateCollectionViewLayout.h"
#import "YYITimerManager.h"
#import "YYILocalStorageManager.h"
#import "UIScrollView+YYIScrollEdgeEffect.h"

@interface YYICandidateWordsExpandView ()<UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout, YYIVerticalScrollViewDelegate> {
    NSArray *_punctuations;
    YYICandidateCollectionViewLayout *_expandCollectionViewLayout;
    BOOL _isLoading;
    NSMutableArray *_allWords;
    float _fontSize;
    BOOL _suppressNextSelection;
}
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *leftConstraint;
@property (nonatomic, strong) NSMutableArray <NSNumber *> *itemWidths;
@property (weak, nonatomic) IBOutlet UICollectionView *expandCollectionView;
@property (weak, nonatomic) IBOutlet UIButton *deleteButton;
@property (weak, nonatomic) IBOutlet UIButton *pageUpButton;
@property (weak, nonatomic) IBOutlet UIButton *pageDownButton;
@property (weak, nonatomic) IBOutlet UIButton *resetButton;
@property (weak, nonatomic) IBOutlet UIButton *backButton;
@property (weak, nonatomic) IBOutlet YYIVerticalScrollView *leftView;
@property (weak, nonatomic) IBOutlet UIView *rightContainerView;
@end
static NSString *KCandidateWordCellIdentifier = @"KCandidateWordCellIdentifier";
static NSUInteger kRowCount = 5;
static NSString *kCandidateWordDeleteTimer = @"kCandidateWordDeleteTimer";

@implementation YYICandidateWordsExpandView
+ (YYICandidateWordsExpandView *)showInView:(UIView *)view words:(NSArray<NSString *> *)words pinyins:(NSArray *)pinyins {
    YYICandidateWordsExpandView *v = [YYICandidateWordsExpandView new];
    v.words = words;
    v.pinyins = pinyins;

    [view addSubview:v];
    v.translatesAutoresizingMaskIntoConstraints = NO;
    [v.leftAnchor constraintEqualToAnchor:view.leftAnchor].active = YES;
    [v.bottomAnchor constraintEqualToAnchor:view.bottomAnchor].active = YES;
    [v.topAnchor constraintEqualToAnchor:view.topAnchor].active = YES;
    [v.rightAnchor constraintEqualToAnchor:view.rightAnchor].active = YES;
    return v;
}

- (void)setupUI {
    [super setupUI];
    _showPinyin = YES;
    _fontSize = [YYILocalStorageManager share].candidateFontSize;
    _resetButton.titleLabel.font = [UIFont systemFontOfSize:_fontSize];
    _backButton.titleLabel.font = [UIFont systemFontOfSize:_fontSize];
    _resetButton.titleLabel.adjustsFontSizeToFitWidth = YES;
    _resetButton.titleLabel.minimumScaleFactor = 0.8;
    _backButton.titleLabel.adjustsFontSizeToFitWidth = YES;
    _backButton.titleLabel.minimumScaleFactor = 0.8;
    _pageUpButton.enabled = NO;
    YYINineChineseModel *model = [YYISymbolManager nineChineseKeyboardSymbolWithSwitchKey:NO];
    _punctuations = model.punctuations;

    _expandCollectionViewLayout = (YYICandidateCollectionViewLayout *)_expandCollectionView.collectionViewLayout;
    _expandCollectionView.delaysContentTouches = NO;
    [_expandCollectionView registerNib:[UINib nibWithNibName:@"YYICandidateWordCell" bundle:[NSBundle mainBundle]] forCellWithReuseIdentifier:KCandidateWordCellIdentifier];

    _leftView.delegate = self;
    _leftView.fontSize = _fontSize;
    [self applyColors];
    UILongPressGestureRecognizer *longPressGestureRecognizer = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongDelete:)];
    [_deleteButton addGestureRecognizer:longPressGestureRecognizer];

    // 长按候选词删除用户词（系统词库词不生效），不吞掉正常点击
    UILongPressGestureRecognizer *candidateLongPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleCandidateLongPress:)];
    candidateLongPress.minimumPressDuration = 0.4;
    candidateLongPress.cancelsTouchesInView = NO;
    [_expandCollectionView addGestureRecognizer:candidateLongPress];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self applyColors];
        }
    }
}

- (void)applyColors {
    self.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    _leftView.backgroundColor = [UIColor yyi_colorWithLightColor:[UIColor colorWithRed:0.949 green:0.957 blue:0.961 alpha:0.847] darkColor:[UIColor yyi_colorWithHexString:@"#1C1C1E"]];
    _rightContainerView.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#E3E3E3" darkHexString:@"#3A3A3C"];
    _expandCollectionView.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#DBE2EC" darkHexString:@"#1C1C1E"];
    _expandCollectionView.indicatorStyle = UIScrollViewIndicatorStyleDefault;
    UIColor *tintColor = [UIColor yyi_textColor];
    _resetButton.tintColor = tintColor;
    _backButton.tintColor = tintColor;
    _pageUpButton.tintColor = tintColor;
    _pageDownButton.tintColor = tintColor;
    _deleteButton.tintColor = tintColor;
}

- (void)handleCandidateLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateEnded ||
        gesture.state == UIGestureRecognizerStateCancelled ||
        gesture.state == UIGestureRecognizerStateFailed) {
        __weak typeof(self) wSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(wSelf) strongSelf = wSelf;
            if (strongSelf) {
                strongSelf->_suppressNextSelection = NO;
            }
        });
        return;
    }
    if (gesture.state != UIGestureRecognizerStateBegan) {
        return;
    }
    _suppressNextSelection = YES;
    CGPoint point = [gesture locationInView:_expandCollectionView];
    NSIndexPath *indexPath = [_expandCollectionView indexPathForItemAtPoint:point];
    if (!indexPath || indexPath.row >= _allWords.count) {
        return;
    }
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:didLongPressAtIndex:text:)]) {
        [self.delegate candidateWordsView:self didLongPressAtIndex:indexPath.row text:_allWords[indexPath.row]];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _leftView.rowHeight = CGRectGetHeight(self.bounds) / kRowCount + 0.5;
    [_expandCollectionView yyi_disableScrollEdgeEffect];
}

#pragma mark - Actions

- (IBAction)delInput {
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:shouldDoAction:)]) {
        [self.delegate candidateWordsView:self shouldDoAction:YYICandidateWordsActionDel];
    }
}

- (void)handleLongDelete:(UILongPressGestureRecognizer *)longPress {
    switch (longPress.state) {
        case UIGestureRecognizerStateBegan: {
            
            [_deleteButton setHighlighted:YES];
            [[YYITimerManager sharedInstance] scheduledTimerWithName:kCandidateWordDeleteTimer timeInterval:0.05 queue:dispatch_get_main_queue() repeats:YES action:^{
                if ([self.delegate respondsToSelector:@selector(candidateWordsView:shouldDoAction:)]) {
                    [self.delegate candidateWordsView:self shouldDoAction:YYICandidateWordsActionDel];
                }
            }];
        }
        case UIGestureRecognizerStateChanged:
            break;

        default:
            [[YYITimerManager sharedInstance] cancelTimerWithName:kCandidateWordDeleteTimer];
            
            [_deleteButton setHighlighted:NO];
            break;
    }
}

- (IBAction)resetinput {
    [self back];
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:shouldDoAction:)]) {
        [self.delegate candidateWordsView:self shouldDoAction:YYICandidateWordsActionReset];
    }
}

- (IBAction)prePage {
  
    // 不相等，意味着正在滚动，则直接到目标位置
    CGFloat height = CGRectGetHeight(self.expandCollectionView.bounds);
    CGFloat targetY;
    if (!CGPointEqualToPoint(self.expandCollectionView.contentOffset, _expandCollectionViewLayout.proposedContentOffset)) {
        targetY = _expandCollectionViewLayout.proposedContentOffset.y;
    } else {
        targetY = _expandCollectionView.contentOffset.y;
    }
    _expandCollectionViewLayout.proposedContentOffset = CGPointMake(0, MAX(targetY - height - 2.5, 0));
    [self.expandCollectionView setContentOffset:_expandCollectionViewLayout.proposedContentOffset animated:YES];

}

- (IBAction)nextPage {

    CGFloat height = CGRectGetHeight(self.expandCollectionView.bounds);
    CGFloat targetY;
    if (!CGPointEqualToPoint(self.expandCollectionView.contentOffset, _expandCollectionViewLayout.proposedContentOffset)) {
        targetY = _expandCollectionViewLayout.proposedContentOffset.y;
    } else {
        targetY = _expandCollectionView.contentOffset.y;
    }
    _expandCollectionViewLayout.proposedContentOffset = CGPointMake(0, MAX(0, MIN(targetY + height + 2.5, _expandCollectionView.contentSize.height - height)));
    [self.expandCollectionView setContentOffset:_expandCollectionViewLayout.proposedContentOffset animated:YES];
}

- (IBAction)back {
    
    [self remove];
}
- (void)remove {
    [self removeFromSuperview];
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:shouldExpand:)]) {
        [self.delegate candidateWordsView:self shouldExpand:NO];
    }
}

- (void)updatePageButton {
    _pageDownButton.enabled = fabs(_expandCollectionView.contentOffset.y + CGRectGetHeight(_expandCollectionView.bounds) - _expandCollectionView.contentSize.height) > 1;
    _pageUpButton.enabled = _expandCollectionView.contentOffset.y != 0;
}

- (void)loadMore {
    if (_isLoading) {
        return;
    }
    _isLoading = YES;
    NSArray *words = [self.delegate candidateWordsView:self loadMoreFromIndex:_allWords.count];
    if (words.count == 0) {
        _isLoading = NO;
        return;
    }
    for (NSString *word in words) {
        CGFloat width = [self widthWithText:word maxSize:CGSizeMake(MAXFLOAT, CGRectGetHeight(self.bounds)) font:[UIFont systemFontOfSize:_fontSize]] + 26;
        [_itemWidths addObject:@(width)];
    }
    
    [_allWords addObjectsFromArray:words];
 
    [self.expandCollectionView reloadData];
    _isLoading = NO;
}
#pragma mark - delegate


- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {

    return _allWords.count;
}

- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    YYICandidateWordCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:KCandidateWordCellIdentifier forIndexPath:indexPath];
    cell.titleLabel.text = _allWords[indexPath.row];
    cell.titleLabel.font = [UIFont systemFontOfSize:_fontSize];
    cell.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#2C2C2E"];
    cell.titleLabel.textColor = [UIColor yyi_textColor];

    return cell;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat width = [_itemWidths[indexPath.row] floatValue];
    return CGSizeMake(width, CGRectGetHeight(self.bounds)/kRowCount);
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (_suppressNextSelection) {
        _suppressNextSelection = NO;
        return;
    }
    [self remove];
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:didSelectedAtIndex:)]) {
        [self.delegate candidateWordsView:self didSelectedAtIndex:indexPath.row];
    }
}
- (void)collectionView:(UICollectionView *)collectionView didHighlightItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView cellForItemAtIndexPath:indexPath];
    cell.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#EEEEEE" darkHexString:@"#3A3A3C"];
    
}

- (void)collectionView:(UICollectionView *)collectionView didUnhighlightItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView cellForItemAtIndexPath:indexPath];
    cell.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#2C2C2E"];
}
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView == _expandCollectionView) {
        if (scrollView.contentOffset.y + scrollView.bounds.size.height >= scrollView.contentSize.height - CGRectGetHeight(self.bounds)/kRowCount) {
            [self loadMore];
        }
    }
}
#pragma mark ---UIScrollView
- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    [self updatePageButton];
}
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView {
    [self updatePageButton];
}

#pragma mark ---YYIVerticalScrollView
- (void)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView didSelectedAtIndex:(NSInteger)index {
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:didSelectedPinyinAtIndex:)]) {
        [self.delegate candidateWordsView:self didSelectedPinyinAtIndex:index];
    }
}

- (NSString *)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView textAtIndex:(NSInteger)index {
    return _pinyins[index];
}

- (NSInteger)verticalScrollViewNumerOfItem:(YYIVerticalScrollView *)verticalScrollView {
    return _pinyins.count;
}
#pragma mark - setter && getter
- (void)setWords:(NSArray<NSString *> *)words {
    _words = [words copy];
    _allWords = [words mutableCopy];
    if (_allWords.count == 0) {
        [self remove];
    }
    _itemWidths = [NSMutableArray array];
    for (NSString *word in _allWords) {
        CGFloat width = [self widthWithText:word maxSize:CGSizeMake(MAXFLOAT, CGRectGetHeight(self.bounds)) font:[UIFont systemFontOfSize:_fontSize]] + 26;
        [_itemWidths addObject:@(width)];
    }
    [self.expandCollectionView reloadData];
    self.expandCollectionView.contentOffset = CGPointZero;
}

- (void)setPinyins:(NSArray<NSString *> *)pinyins {
    _pinyins = [pinyins copy];
    [self updateLeftColumn];
}

- (void)setShowPinyin:(BOOL)showPinyin {
    if (_showPinyin == showPinyin) {
        return;
    }
    _showPinyin = showPinyin;
    [self updateLeftColumn];
}

- (void)updateLeftColumn {
    BOOL visible = _showPinyin && _pinyins.count > 0;
    _leftConstraint.constant = visible ? 64 : 0;
    _leftView.hidden = !visible;
    [_leftView reloadData];
    [self setNeedsLayout];
}

#pragma mark - Helper
- (CGFloat)widthWithText:(NSString *)text maxSize:(CGSize)maxSize font:(UIFont *)font {
    NSMutableDictionary *attrs = [NSMutableDictionary dictionary];
    [attrs setValue:font forKey:NSFontAttributeName];
    CGSize size = [text boundingRectWithSize:maxSize options:NSStringDrawingUsesLineFragmentOrigin attributes:attrs context:nil].size;
    return size.width;
}

@end




