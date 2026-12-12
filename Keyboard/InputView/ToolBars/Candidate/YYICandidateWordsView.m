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
}
@property (nonatomic, strong) NSMutableArray <NSNumber *> *itemWidths;

@property (weak, nonatomic) IBOutlet UICollectionView *collectionView;
@property (weak, nonatomic) IBOutlet UIView *buttonContainerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *rightConstraint;
@property (weak, nonatomic) IBOutlet UIButton *actionButton;
@property (nonatomic, weak) YYICandidateWordsExpandView *expandView;


@end
static NSString *KCandidateWordCellIdentifier = @"KCandidateWordCellIdentifier";
@implementation YYICandidateWordsView
- (void)layoutSubviews {
    [super layoutSubviews];
    [_collectionView yyi_disableTopScrollEdgeEffect];
}

#pragma mark - UIs
- (void)setupUI {
    [super setupUI];
    _fontSize = [YYILocalStorageManager share].candidateFontSize;
    UICollectionViewFlowLayout *layout = (UICollectionViewFlowLayout *)_collectionView.collectionViewLayout;
    layout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
    layout.minimumLineSpacing = 0;
    layout.minimumInteritemSpacing = 0;
    _collectionView.showsHorizontalScrollIndicator = NO;
    [_collectionView registerNib:[UINib nibWithNibName:@"YYICandidateWordCell" bundle:[NSBundle mainBundle]] forCellWithReuseIdentifier:KCandidateWordCellIdentifier];

    _buttonContainerView.layer.shadowColor = [UIColor yyi_colorWithHexString:@"#A9B1C1"].CGColor;
    _buttonContainerView.layer.shadowOffset = CGSizeMake(0, 1);
    _buttonContainerView.layer.shadowRadius = 3;
    _buttonContainerView.layer.shadowOpacity = 0.57;

    // 长按候选词删除用户词（系统词库词不生效）
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleCandidateLongPress:)];
    longPress.minimumPressDuration = 0.4;
    [_collectionView addGestureRecognizer:longPress];
}

- (void)handleCandidateLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) {
        return;
    }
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
    cell.titleLabel.textAlignment = NSTextAlignmentLeft;
    cell.backgroundColor = [UIColor clearColor];


    if (!_isThink && indexPath.row == 0) {
        cell.titleLabel.textColor = [UIColor yyi_colorWithHexString:@"#0251FF"];
    } else {
        cell.titleLabel.textColor = [UIColor yyi_colorWithHexString:@"#131415"];
    }
    return cell;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat width = [_itemWidths[indexPath.row] floatValue];

    return CGSizeMake(width, CGRectGetHeight(collectionView.bounds));

}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {


    [self.delegate candidateWordsView:self didSelectedAtIndex:indexPath.row];

}

#pragma mark - setter && getter

- (void)setWords:(NSArray<NSString *> *)words {
    _words = [words copy];
    self.hidden = words.count == 0;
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
    _actionButton.hidden = _isThink ? YES : NO;
}

- (void)setPinyin:(NSArray<NSString *> *)pinyin {
    _pinyin = [pinyin copy];
    _expandView.pinyins = _pinyin;
}

#pragma mark - Helper
- (CGFloat)widthWithText:(NSString *)text maxSize:(CGSize)maxSize font:(UIFont *)font {
    NSMutableDictionary *attrs = [NSMutableDictionary dictionary];
    [attrs setValue:font forKey:NSFontAttributeName];
    CGSize size = [text boundingRectWithSize:maxSize options:NSStringDrawingUsesLineFragmentOrigin attributes:attrs context:nil].size;
    return size.width + 28;
}

@end
