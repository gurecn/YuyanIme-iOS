//
//  YYIEmojiViewController.m
//  Keyboard
//
//

#import "YYIEmojiViewController.h"
#import "YYIHorizontalScrollView.h"
#import "YYISymbolManager.h"
#import "YYISymbolKeyboardCell.h"
#import "YYIProposedAligmentFlowLayout.h"
#import "UIColor+YYIColor.h"
#import "UIColor+YYIColorStandard.h"
#import "YYITimerManager.h"
#import "YYIKeyboardLocalStorage.h"
#import "YYIEmptyView.h"

@interface YYIEmojiViewController ()<UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout, YYIHorizontalScrollViewDelegate, UIScrollViewDelegate> {
    NSArray <YYIEmojiTypeModel *> *_dataArray;
    NSInteger _selectedIndex;
}
@property (weak, nonatomic) IBOutlet UIView *delView;
@property (weak, nonatomic) IBOutlet UIButton *delButton;
@property (weak, nonatomic) IBOutlet UIButton *backButton;
@property (weak, nonatomic) IBOutlet YYIHorizontalScrollView *bottomView;
@property (weak, nonatomic) IBOutlet UICollectionView *collectionView;


/// 常用表情
@property (nonatomic, strong) NSMutableArray *commonSymbol;
@property (nonatomic, strong) YYIEmptyView *emptyView;

@end
static NSInteger kRowCount = 4;
static NSInteger kColumnCount = 8;
static NSString *kDelTag = @"kDelTag";
static NSString *kDeleteTimer = @"kEmojiDeleteTimer";
static NSString *kSymbolKeyboardReuseIdentifier = @"kSymbolKeyboardReuseIdentifier";
static NSString *kSelectedTabIndex = @"kSelectedTabIndex";
static NSString *kYYIEmojiHistory = @"kYYIEmojiHistory";
@implementation YYIEmojiViewController

- (void)viewDidLoad {
    [super viewDidLoad];
   
    YYIEmojiTypeModel *commonModel = [[YYIEmojiTypeModel alloc] init];
    commonModel.type = @"常用";
    NSArray *history = [[NSUserDefaults standardUserDefaults] objectForKey:kYYIEmojiHistory];
    if ([history isKindOfClass:[NSArray class]]) {
        commonModel.symbols = history;
        self.commonSymbol = [history mutableCopy];
    }
    

    if (!self.commonSymbol) {
        self.commonSymbol = [NSMutableArray array];
    }
    NSMutableArray *list = [NSMutableArray array];
    [list addObject:commonModel];
    [list addObjectsFromArray:[YYISymbolManager getEmojiSymbol]];
    self->_dataArray = list.copy;
    for (NSInteger index = 0; index < _dataArray.count; index ++) {
        YYIEmojiTypeModel *model = _dataArray[index];
        // 右上角空出来一个，防止被删除按钮永久遮挡
        NSMutableArray *array = [NSMutableArray arrayWithArray:model.symbols];
        if (array.count > 7) {
            [array insertObject:@"" atIndex:7];
        }
        model.symbols = array;
    }
    [self setupUI];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CAShapeLayer *maskLayer = [CAShapeLayer layer];
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:_delButton.bounds byRoundingCorners:UIRectCornerTopLeft | UIRectCornerBottomLeft cornerRadii:CGSizeMake(16, 16)];
    maskLayer.path = path.CGPath;
    _delButton.layer.mask = maskLayer;

    self.emptyView.frame = self.collectionView.frame;
}

- (void)dealloc {
    NSMutableArray *symbols = [NSMutableArray array];
    for (NSString *symbol in self.commonSymbol) {
        if (symbol.length > 0) {
            [symbols addObject:symbol];
        }
    }
    
    [[NSUserDefaults standardUserDefaults] setObject:symbols forKey:kYYIEmojiHistory];
    
    [[YYITimerManager sharedInstance] cancelTimerWithName:kDeleteTimer];
}

#pragma mark - UIs
- (void)setupUI {
    if ([[NSUserDefaults standardUserDefaults] valueForKey:kSelectedTabIndex]) {
        _selectedIndex = [[NSUserDefaults standardUserDefaults] integerForKey:kSelectedTabIndex];
    } else {
        _selectedIndex = 1;
    }
    

    self.view.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#DBE2EC" darkHexString:@"#1C1C1E"];
    _bottomView.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#EDEEF3" darkHexString:@"#2C2C2E"];
    _backButton.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#EDEEF3" darkHexString:@"#2C2C2E"];
    [_backButton setTitleColor:[UIColor blue_1] forState:UIControlStateNormal];

    _delButton.backgroundColor = [UIColor yyi_colorWithLightColor:[[UIColor yyi_colorWithHexString:@"#A9B1C1"] colorWithAlphaComponent:0.2]
                                                           darkColor:[[UIColor whiteColor] colorWithAlphaComponent:0.15]];
    UIImage *deleteImage = [[UIImage imageNamed:@"sdk_skb_key_delete_icon"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [_delButton setImage:deleteImage forState:UIControlStateNormal];
    [_delButton setImage:deleteImage forState:UIControlStateHighlighted];
    _delButton.tintColor = [UIColor yyi_textColor];
    UILongPressGestureRecognizer *longpress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    [_delButton addGestureRecognizer:longpress];

    _backButton.layer.shadowColor = [UIColor yyi_colorWithLightHexString:@"#A9B1C1" darkHexString:@"#000000"].CGColor;
    _backButton.layer.shadowRadius = 3;
    _backButton.layer.shadowOpacity = 0.57;
    _backButton.layer.shadowOffset = CGSizeMake(-1, 0);


    YYIProposedAligmentFlowLayout *layout = (YYIProposedAligmentFlowLayout *)_collectionView.collectionViewLayout;
    layout.minimumLineSpacing = 0;
    layout.minimumInteritemSpacing = 0;

    _collectionView.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    [_collectionView registerNib:[UINib nibWithNibName:NSStringFromClass([YYISymbolKeyboardCell class]) bundle:[NSBundle bundleForClass:[self class]]] forCellWithReuseIdentifier:kSymbolKeyboardReuseIdentifier];


    NSMutableArray *titles = [NSMutableArray array];
    for (YYIEmojiTypeModel *model in _dataArray) {
        [titles addObject:model.type ? : @""];
    }
    self.bottomView.data = titles;
    _bottomView.delegate = self;
    _bottomView.selectedIndex = _selectedIndex;
    if (_bottomView.selectedIndex == 0 && self.commonSymbol.count == 0) {
        [self.view insertSubview:self.emptyView aboveSubview:self.collectionView];
    } else {
        [self.emptyView removeFromSuperview];
    }
    [_collectionView reloadData];
}

- (IBAction)back {
    if ([self.delegate respondsToSelector:@selector(operationView:shouldDoAction:)]) {
        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
    }
}

- (IBAction)backDelete {
    if ([self.delegate respondsToSelector:@selector(operationView:shouldDoAction:)]) {
        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationBackDelete];
    }
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)longPress {
    switch (longPress.state) {
        case UIGestureRecognizerStateBegan:
        {
            [[YYITimerManager sharedInstance] scheduledTimerWithName:kDeleteTimer timeInterval:0.05 queue:dispatch_get_main_queue() repeats:YES action:^{
                [self backDelete];
            }];
        }
        case UIGestureRecognizerStateChanged:
            break;
        default:
            [[YYITimerManager sharedInstance] cancelTimerWithName:kDeleteTimer];
            break;
    }


}

- (void)changeNoramlSymbol:(NSString *)emoji {
    [self.commonSymbol removeObject:emoji];
    [self.commonSymbol insertObject:emoji atIndex:0];
    [self.commonSymbol removeObject:@""];
    if (self.commonSymbol.count > 7) {
        [self.commonSymbol insertObject:@"" atIndex:7];
    }
}

#pragma mark - delegate
#pragma mark ---UICollectionView
- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    YYISymbolKeyboardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kSymbolKeyboardReuseIdentifier forIndexPath:indexPath];
    cell.titleLabel.text = _dataArray[_selectedIndex].symbols[indexPath.row];
    cell.titleLabel.font = [UIFont systemFontOfSize:28];
    cell.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    return cell;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return _dataArray[_selectedIndex].symbols.count;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if ([self.delegate respondsToSelector:@selector(operationView:confirmText:)]) {
        YYIEmojiTypeModel *symbolsModel = _dataArray[_selectedIndex];
        NSString *emoji = symbolsModel.symbols[indexPath.row];
        [self changeNoramlSymbol:emoji];
        [self.delegate operationView:self confirmText:emoji];
    }
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat width = CGRectGetWidth(collectionView.frame) /kColumnCount;
    CGFloat height = CGRectGetHeight(collectionView.frame)/kRowCount;
    return CGSizeMake(width, height);
}

#pragma mark ---YYIHorizontalScrollViewDelegate

- (void)horizontalScrollView:(YYIHorizontalScrollView *)horizontalScrollView didSelectedAtIndex:(NSInteger)index {
    _selectedIndex = index;
    _dataArray.firstObject.symbols = self.commonSymbol.copy;
    [_collectionView reloadData];

    if (index == 0 && self.commonSymbol.count == 0) {
        [self.view insertSubview:self.emptyView aboveSubview:self.collectionView];
    } else {
        [self.emptyView removeFromSuperview];
    }

    [[NSUserDefaults standardUserDefaults] setInteger:index forKey:kSelectedTabIndex];
}

#pragma mark - setter && getter

- (YYIEmptyView *)emptyView {
    if (!_emptyView) {
        _emptyView = [YYIEmptyView emptyViewWithImage:[UIImage imageNamed:@"yyi_empty_symbol"] message:@"您还没有经常使用的表情"];
        _emptyView.topOffset = 0;
    }
    return _emptyView;
}

@end





