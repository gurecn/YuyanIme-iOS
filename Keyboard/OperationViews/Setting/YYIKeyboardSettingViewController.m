//
//  YYIKeyboardSettingView.m
//  Keyboard
//
//

#import "YYIKeyboardSettingViewController.h"
#import "YYIKeyboardSettingCell.h"
#import "YYIKeyboardSettingModel.h"
#import "UIColor+YYIColorStandard.h"
#import "UIColor+YYIColor.h"
#import "YYIKeyboardLocalStorage.h"
#import "YYILocalStorageManager.h"
#import "YYIInputView.h"
@interface YYIKeyboardSettingViewController ()<UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout, UIGestureRecognizerDelegate> {
    NSArray <YYIKeyboardSettingModel *> *_dataArray;
    NSInteger _pageCount;
    BOOL _menuEditMode;
    BOOL _draggingMenuItem;
}

@property (weak, nonatomic) IBOutlet UIPageControl *pageControl;
@property (weak, nonatomic) IBOutlet UICollectionView *collectionView;
@end


static NSInteger kNumberForPage = 8;
@implementation YYIKeyboardSettingViewController
- (void)viewDidLoad {
    [super viewDidLoad];

    [self loadMenuData];
    [self configCollectionView];

    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleMenuLongPress:)];
    longPress.minimumPressDuration = 0.3;
    longPress.delegate = self;
    [_collectionView addGestureRecognizer:longPress];

    UIColor *backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    self.view.backgroundColor = backgroundColor;
    _collectionView.backgroundColor = backgroundColor;
    _pageControl.pageIndicatorTintColor = [UIColor yyi_colorWithLightHexString:@"#D8D8D8" darkHexString:@"#48484A"];

    _pageControl.numberOfPages = MAX(1, _pageCount);
    _pageControl.currentPageIndicatorTintColor = [UIColor gray_2];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.collectionView.collectionViewLayout invalidateLayout];
}

#pragma mark - 菜单数据

- (void)loadMenuData {
    NSMutableArray<YYIKeyboardSettingModel *> *models = [NSMutableArray array];
    for (NSString *menuID in [[YYIKeyboardLocalStorage share] menuOrderItems]) {
        [models addObject:[YYIKeyboardSettingModel modelWithMenuID:menuID]];
    }
    _dataArray = [models copy];
    _pageCount = _dataArray.count / kNumberForPage + (_dataArray.count % kNumberForPage == 0 ? 0 : 1);
    _pageControl.numberOfPages = MAX(1, _pageCount);
}

- (void)enterMenuEditMode {
    if (_menuEditMode) {
        return;
    }
    _menuEditMode = YES;
    [self reloadMenuState];
    if ([self.hostView isKindOfClass:[YYIInputView class]]) {
        [(YYIInputView *)self.hostView setToolBarMenuEditMode:YES];
    }
}

- (void)reloadMenuState {
    [self loadMenuData];
    _collectionView.allowsSelection = !_menuEditMode;
    [_collectionView reloadData];
    [self.collectionView.collectionViewLayout invalidateLayout];
}

- (void)toggleBarItem:(NSString *)menuID {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    NSMutableArray<NSString *> *bar = [[storage menuBarItems] mutableCopy];
    if ([bar containsObject:menuID]) {
        [bar removeObject:menuID];
    } else {
        [bar addObject:menuID];
    }
    [storage saveMenuBar:bar];
    if ([self.hostView isKindOfClass:[YYIInputView class]]) {
        [(YYIInputView *)self.hostView reloadMenuCustomState];
    } else {
        [self reloadMenuState];
    }
}

- (void)persistMenuOrder {
    NSMutableArray<NSString *> *ids = [NSMutableArray array];
    for (YYIKeyboardSettingModel *model in _dataArray) {
        if (model.menuID.length > 0) {
            [ids addObject:model.menuID];
        }
    }
    [[YYIKeyboardLocalStorage share] saveMenuOrder:ids];
}

#pragma mark - 长按拖拽排序

- (void)handleMenuLongPress:(UILongPressGestureRecognizer *)gesture {
    if (!_menuEditMode) {
        return;
    }
    UICollectionView *collectionView = self.collectionView;
    CGPoint location = [gesture locationInView:collectionView];
    switch (gesture.state) {
        case UIGestureRecognizerStateBegan: {
            NSIndexPath *indexPath = [collectionView indexPathForItemAtPoint:location];
            if (indexPath == nil || indexPath.item >= _dataArray.count) {
                return;
            }
            _draggingMenuItem = YES;
            [collectionView beginInteractiveMovementForItemAtIndexPath:indexPath];
            break;
        }
        case UIGestureRecognizerStateChanged:
            if (_draggingMenuItem) {
                [collectionView updateInteractiveMovementTargetPosition:location];
            }
            break;
        case UIGestureRecognizerStateEnded:
            if (_draggingMenuItem) {
                _draggingMenuItem = NO;
                [collectionView endInteractiveMovement];
                [self persistMenuOrder];
                [collectionView reloadData];
            }
            break;
        default:
            if (_draggingMenuItem) {
                _draggingMenuItem = NO;
                [collectionView cancelInteractiveMovement];
                [collectionView reloadData];
            }
            break;
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    // 角标按钮的点击不触发拖拽
    if ([touch.view isKindOfClass:[UIControl class]]) {
        return NO;
    }
    return YES;
}

#pragma mark - UIs
- (void)configCollectionView {
    [_collectionView registerNib:[UINib nibWithNibName:@"YYIKeyboardSettingCell" bundle:[NSBundle mainBundle]] forCellWithReuseIdentifier:@"cell"];

    UICollectionViewFlowLayout *layout = (UICollectionViewFlowLayout *)_collectionView.collectionViewLayout;
    layout.minimumLineSpacing = 0;
    layout.minimumInteritemSpacing = 0;
}

#pragma mark - Actions

- (IBAction)pageControlValueChanged:(UIPageControl *)sender {
    [_collectionView setContentOffset:CGPointMake(sender.currentPage * CGRectGetWidth(_collectionView.bounds), 0) animated:YES];
}
#pragma mark - delegate
#pragma mark ---UICollectionView
- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    YYIKeyboardSettingCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"cell" forIndexPath:indexPath];
    if (indexPath.row >= _dataArray.count) {
        cell.titleLabel.text = nil;
        cell.imageView.image = nil;
        cell.badgeButton.hidden = YES;
        cell.badgeTapHandler = nil;
        return cell;
    }
    YYIKeyboardSettingModel *model = _dataArray[indexPath.row];
    BOOL oneHandedActive = model.operation == YYIKeyboardOperationOneHanded && [YYIKeyboardLocalStorage share].isOneHandedEnabled;
    // 未开启完全访问时剪贴板 / 常用语入口置灰，点击仍走 delegate，由键盘层提示原因
    BOOL accessDisabled = (model.operation == YYIKeyboardOperationShortcutPhrase || model.operation == YYIKeyboardOperationClipboard) && ![YYILocalStorageManager share].hasFullAccess;
    cell.titleLabel.text = model.title;
    UIImage *image = [UIImage imageNamed:model.imageName];
    cell.imageView.image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    if (accessDisabled) {
        cell.imageView.tintColor = [UIColor yyi_colorWithLightHexString:@"#C7C7CC" darkHexString:@"#5A5A5E"];
        cell.titleLabel.textColor = [UIColor yyi_colorWithLightHexString:@"#C7C7CC" darkHexString:@"#5A5A5E"];
    } else {
        cell.imageView.tintColor = oneHandedActive ? [UIColor blue_1] : [UIColor yyi_textColor];
        cell.titleLabel.textColor = oneHandedActive ? [UIColor blue_1] : [UIColor yyi_colorWithLightHexString:@"#878787" darkHexString:@"#A7A7AD"];
    }

    cell.badgeButton.hidden = !_menuEditMode;
    if (_menuEditMode) {
        BOOL inBar = [[[YYIKeyboardLocalStorage share] menuBarItems] containsObject:model.menuID];
        UIImage *badgeImage = [[UIImage imageNamed:inBar ? @"ic_menu_minus" : @"ic_menu_plus"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        [cell.badgeButton setImage:badgeImage forState:UIControlStateNormal];
        cell.badgeButton.tintColor = [UIColor blue_1];
        __weak typeof(self) weakSelf = self;
        NSString *menuID = model.menuID;
        cell.badgeTapHandler = ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self) {
                return;
            }
            [self toggleBarItem:menuID];
        };
        [cell setNeedsLayout];
    } else {
        cell.badgeTapHandler = nil;
    }

    return cell;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return _dataArray.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    return CGSizeMake(CGRectGetWidth(collectionView.frame)/4, CGRectGetHeight(collectionView.frame)/2);
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (_menuEditMode || indexPath.row >= _dataArray.count) {
        return;
    }
    YYIKeyboardSettingModel *model = _dataArray[indexPath.row];
    [self.delegate operationView:self shouldDoAction:model.operation];
}

- (BOOL)collectionView:(UICollectionView *)collectionView canMoveItemAtIndexPath:(NSIndexPath *)indexPath {
    return _menuEditMode && indexPath.item < _dataArray.count;
}

- (void)collectionView:(UICollectionView *)collectionView moveItemAtIndexPath:(NSIndexPath *)sourceIndexPath toIndexPath:(NSIndexPath *)destinationIndexPath {
    if (sourceIndexPath.item >= _dataArray.count) {
        return;
    }
    NSMutableArray<YYIKeyboardSettingModel *> *array = [_dataArray mutableCopy];
    YYIKeyboardSettingModel *model = array[sourceIndexPath.item];
    [array removeObjectAtIndex:sourceIndexPath.item];
    NSInteger index = MIN(destinationIndexPath.item, (NSInteger)array.count);
    [array insertObject:model atIndex:index];
    _dataArray = [array copy];
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    NSInteger index = (NSInteger) scrollView.contentOffset.x / CGRectGetWidth(scrollView.bounds);
    _pageControl.currentPage = index;
}

@end




