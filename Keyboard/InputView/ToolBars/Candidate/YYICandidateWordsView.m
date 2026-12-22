//
//  YYICandidateWordsView.m
//  YYIKeyboard
//
//

#import "YYICandidateWordsView.h"
#import "YYICandidateWordCell.h"
#import "UIColor+YYIColor.h"
#import "YYIDividedLayoutView.h"
#import "YYIVerticalScrollView.h"
#import "YYICandidateWordsExpandView.h"
#import "YYILocalStorageManager.h"
#import "UIScrollView+YYIScrollEdgeEffect.h"
@interface YYICandidateWordsView ()<UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout> {
    float _fontSize;
    BOOL _suppressNextSelection;
    NSInteger _selectedIndex;
    BOOL _buttonContainerAtStart;
    NSArray<NSLayoutConstraint *> *_originalButtonConstraints;
    NSLayoutConstraint *_buttonLeadingConstraint;
    NSLayoutConstraint *_collectionAfterButtonConstraint;
    NSLayoutConstraint *_collectionTrailingConstraint;
}
@property (nonatomic, strong) NSMutableArray <NSNumber *> *itemWidths;

@property (weak, nonatomic) IBOutlet UICollectionView *collectionView;
@property (weak, nonatomic) IBOutlet UIView *buttonContainerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *rightConstraint;
@property (weak, nonatomic) IBOutlet UIButton *actionButton;
@property (weak, nonatomic) IBOutlet UIButton *clearButton;
@property (weak, nonatomic) IBOutlet UIView *separatorView;
@property (nonatomic, weak) YYICandidateWordsExpandView *expandView;


@end
static NSString *KCandidateWordCellIdentifier = @"KCandidateWordCellIdentifier";
@implementation YYICandidateWordsView
- (void)layoutSubviews {
    [super layoutSubviews];
    [_collectionView yyi_disableScrollEdgeEffect];
}

#pragma mark - UIs
- (void)setupUI {
    [super setupUI];
    _showPinyin = YES;
    _fontSize = [YYILocalStorageManager share].candidateFontSize;
    UICollectionViewFlowLayout *layout = (UICollectionViewFlowLayout *)_collectionView.collectionViewLayout;
    layout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
    layout.minimumLineSpacing = 0;
    layout.minimumInteritemSpacing = 0;
    _collectionView.showsHorizontalScrollIndicator = NO;
    _collectionView.delaysContentTouches = NO;
    [_collectionView registerNib:[UINib nibWithNibName:@"YYICandidateWordCell" bundle:[NSBundle mainBundle]] forCellWithReuseIdentifier:KCandidateWordCellIdentifier];

    _buttonContainerView.layer.shadowOffset = CGSizeMake(0, 1);
    _buttonContainerView.layer.shadowRadius = 3;
    _buttonContainerView.layer.shadowOpacity = 0.57;
    _separatorView.backgroundColor = [UIColor yyi_dividingLineColor];
    [_clearButton setImage:[[UIImage imageNamed:@"ic_menu_close"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
    [_actionButton setImage:[[UIImage imageNamed:@"ic_menu_arrow_down"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
    _clearButton.hidden = !_isThink;
    _actionButton.hidden = _isThink;
    [self updateColors];

    // 长按候选词删除用户词（系统词库词不生效），不吞掉正常点击
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleCandidateLongPress:)];
    longPress.minimumPressDuration = 0.4;
    longPress.cancelsTouchesInView = NO;
    [_collectionView addGestureRecognizer:longPress];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self updateColors];
        }
    }
}

- (void)updateColors {
    UIColor *shadowColor = [UIColor yyi_colorWithLightColor:[UIColor yyi_colorWithHexString:@"#A9B1C1"] darkColor:[UIColor clearColor]];
    if (@available(iOS 13.0, *)) {
        shadowColor = [shadowColor resolvedColorWithTraitCollection:self.traitCollection];
    }
    _buttonContainerView.layer.shadowColor = shadowColor.CGColor;
    _separatorView.backgroundColor = [UIColor yyi_dividingLineColor];
    UIColor *iconColor = [UIColor yyi_textColor];
    _clearButton.tintColor = iconColor;
    _actionButton.tintColor = iconColor;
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
    // 联想词不参与删除
    if (_isThink) {
        return;
    }
    CGPoint point = [gesture locationInView:_collectionView];
    NSIndexPath *indexPath = [_collectionView indexPathForItemAtPoint:point];
    if (!indexPath || indexPath.row >= _words.count) {
        return;
    }
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:didLongPressAtIndex:text:)]) {
        [self.delegate candidateWordsView:self didLongPressAtIndex:indexPath.row text:_words[indexPath.row]];
    }
}

#pragma mark - Actions
- (IBAction)clearCandidateWords {
    [self.delegate candidateWordsView:self shouldDoAction:YYICandidateWordsActionReset];
    self.words = nil;
}

- (IBAction)shouldEncrypt {
    if (_isThink) {

        [self.delegate candidateWordsView:self shouldDoAction:YYICandidateWordsActionEncryptInputText];

    } else {
        _expandView = [YYICandidateWordsExpandView showInView:self words:_words pinyins:_pinyin];
        _expandView.delegate = _delegate;
        _expandView.showPinyin = self.showPinyin;

        [self.delegate candidateWordsView:self shouldExpand:YES];

    }
}

#pragma mark - delegate
#pragma mark ---UICollectionView
- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return _words.count;
}

- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    YYICandidateWordCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:KCandidateWordCellIdentifier forIndexPath:indexPath];
    cell.titleLabel.text = _words[indexPath.row];
    cell.titleLabel.font = [UIFont systemFontOfSize:_fontSize];
    cell.titleLabel.textAlignment = NSTextAlignmentCenter;
    cell.backgroundColor = [UIColor clearColor];
    [cell setCandidateSelected:indexPath.row == _selectedIndex];
    cell.titleLabel.textColor = [UIColor yyi_textColor];
    return cell;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat width = [_itemWidths[indexPath.row] floatValue];

    return CGSizeMake(width, CGRectGetHeight(collectionView.bounds));

}

- (void)collectionView:(UICollectionView *)collectionView didHighlightItemAtIndexPath:(NSIndexPath *)indexPath {
    _selectedIndex = indexPath.row;
    [self reloadVisibleSelection];
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (_suppressNextSelection) {
        _suppressNextSelection = NO;
        return;
    }
    _selectedIndex = indexPath.row;
    [self reloadVisibleSelection];
    [self.delegate candidateWordsView:self didSelectedAtIndex:indexPath.row];

}

- (void)reloadVisibleSelection {
    for (NSIndexPath *indexPath in self.collectionView.indexPathsForVisibleItems) {
        UICollectionViewCell *cell = [self.collectionView cellForItemAtIndexPath:indexPath];
        if ([cell isKindOfClass:[YYICandidateWordCell class]]) {
            [(YYICandidateWordCell *)cell setCandidateSelected:indexPath.row == _selectedIndex];
        }
    }
}

#pragma mark - setter && getter

- (void)setWords:(NSArray<NSString *> *)words {
    _words = [words copy];
    _selectedIndex = 0;
    self.hidden = words.count == 0;
    if ([self.delegate respondsToSelector:@selector(candidateWordsView:didChangeVisible:)]) {
        [self.delegate candidateWordsView:self didChangeVisible:words.count > 0];
    }
    _itemWidths = [NSMutableArray array];
    for (NSString *word in _words) {
        CGFloat width = [self widthWithText:word maxSize:CGSizeMake(MAXFLOAT, CGRectGetHeight(self.bounds)) font:[UIFont systemFontOfSize:_fontSize]];
        [_itemWidths addObject:@(width)];
    }
    [self.collectionView reloadData];
    self.collectionView.contentOffset = CGPointZero;
    _expandView.words = words;

}

- (void)setIsThink:(BOOL)isThink {
    _isThink = isThink;
    _actionButton.hidden = _isThink;
    _clearButton.hidden = !_isThink;
}

- (void)setPinyin:(NSArray<NSString *> *)pinyin {
    _pinyin = [pinyin copy];
    _expandView.pinyins = _pinyin;
}

- (void)setShowPinyin:(BOOL)showPinyin {
    if (_showPinyin == showPinyin) {
        return;
    }
    _showPinyin = showPinyin;
    _expandView.showPinyin = showPinyin;
}

- (void)setButtonContainerAtStart:(BOOL)atStart {
    if (_buttonContainerAtStart == atStart) {
        return;
    }
    UIView *container = _buttonContainerView.superview;
    if (!container) {
        return;
    }
    _buttonContainerAtStart = atStart;
    if (!_originalButtonConstraints) {
        NSMutableArray<NSLayoutConstraint *> *constraints = [NSMutableArray array];
        for (NSLayoutConstraint *constraint in container.constraints) {
            BOOL collectionLeading = constraint.firstItem == _collectionView && constraint.secondItem == container && constraint.firstAttribute == NSLayoutAttributeLeading;
            BOOL collectionToButton = constraint.firstItem == _buttonContainerView && constraint.secondItem == _collectionView && constraint.firstAttribute == NSLayoutAttributeLeading && constraint.secondAttribute == NSLayoutAttributeTrailing;
            BOOL buttonTrailing = constraint.firstItem == container && constraint.secondItem == _buttonContainerView && constraint.firstAttribute == NSLayoutAttributeTrailing && constraint.secondAttribute == NSLayoutAttributeTrailing;
            if (collectionLeading || collectionToButton || buttonTrailing) {
                [constraints addObject:constraint];
            }
        }
        _originalButtonConstraints = [constraints copy];
        _buttonLeadingConstraint = [NSLayoutConstraint constraintWithItem:_buttonContainerView attribute:NSLayoutAttributeLeading relatedBy:NSLayoutRelationEqual toItem:container attribute:NSLayoutAttributeLeading multiplier:1 constant:0];
        _collectionAfterButtonConstraint = [NSLayoutConstraint constraintWithItem:_collectionView attribute:NSLayoutAttributeLeading relatedBy:NSLayoutRelationEqual toItem:_buttonContainerView attribute:NSLayoutAttributeTrailing multiplier:1 constant:12];
        _collectionTrailingConstraint = [NSLayoutConstraint constraintWithItem:container attribute:NSLayoutAttributeTrailing relatedBy:NSLayoutRelationEqual toItem:_collectionView attribute:NSLayoutAttributeTrailing multiplier:1 constant:0];
    }
    for (NSLayoutConstraint *constraint in _originalButtonConstraints) {
        constraint.active = !atStart;
    }
    _buttonLeadingConstraint.active = atStart;
    _collectionAfterButtonConstraint.active = atStart;
    _collectionTrailingConstraint.active = atStart;
    [container setNeedsLayout];
}

#pragma mark - Helper
- (CGFloat)widthWithText:(NSString *)text maxSize:(CGSize)maxSize font:(UIFont *)font {
    NSMutableDictionary *attrs = [NSMutableDictionary dictionary];
    [attrs setValue:font forKey:NSFontAttributeName];
    CGSize size = [text boundingRectWithSize:maxSize options:NSStringDrawingUsesLineFragmentOrigin attributes:attrs context:nil].size;
    return MAX(size.width + 28, 44);
}

@end
