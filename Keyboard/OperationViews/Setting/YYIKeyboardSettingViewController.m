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
@interface YYIKeyboardSettingViewController ()<UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout> {
    NSArray <YYIKeyboardSettingModel *> *_dataArray;
    NSInteger _pageCount;
}

@property (weak, nonatomic) IBOutlet UIPageControl *pageControl;
@property (weak, nonatomic) IBOutlet UICollectionView *collectionView;
@end


static NSInteger kNumberForPage = 8;
@implementation YYIKeyboardSettingViewController
- (void)viewDidLoad {
    [super viewDidLoad];

    _dataArray = @[
        [YYIKeyboardSettingModel modelWithImageName:@"ic_menu_emoji" title:@"表情" operation:YYIKeyboardOperationEmoji],
        [YYIKeyboardSettingModel modelWithImageName:@"ic_menu_keyboard" title:@"键盘选择" operation:YYIKeyboardOperationSelectKeyboardLayout],
        [YYIKeyboardSettingModel modelWithImageName:@"ic_menu_clipboard" title:@"剪贴板" operation:YYIKeyboardOperationClipboard],
        [YYIKeyboardSettingModel modelWithImageName:@"ic_menu_phrases" title:@"常用语" operation:YYIKeyboardOperationShortcutPhrase],
        [YYIKeyboardSettingModel modelWithImageName:@"ic_menu_height" title:@"键盘调节" operation:YYIKeyboardOperationAdjustKeyboard],
        [YYIKeyboardSettingModel modelWithImageName:@"ic_menu_one_hand" title:@"单手模式" operation:YYIKeyboardOperationOneHanded],
        [YYIKeyboardSettingModel modelWithImageName:@"ic_menu_setting" title:@"更多设置" operation:YYIKeyboardOperationShowMoreSetting],
    ];
    [self configCollectionView];

    UIColor *backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    self.view.backgroundColor = backgroundColor;
    _collectionView.backgroundColor = backgroundColor;
    _pageControl.pageIndicatorTintColor = [UIColor yyi_colorWithLightHexString:@"#D8D8D8" darkHexString:@"#48484A"];

    _pageCount = _dataArray.count / kNumberForPage + (_dataArray.count % kNumberForPage == 0 ? 0 : 1);
    _pageControl.numberOfPages = 1;
    _pageControl.currentPageIndicatorTintColor = [UIColor gray_2];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.collectionView.collectionViewLayout invalidateLayout];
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
        return cell;
    }
    YYIKeyboardSettingModel *model = _dataArray[indexPath.row];
    BOOL oneHandedActive = model.operation == YYIKeyboardOperationOneHanded && [YYIKeyboardLocalStorage share].isOneHandedEnabled;
    cell.titleLabel.text = model.title;
    UIImage *image = [UIImage imageNamed:model.imageName];
    cell.imageView.image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    cell.imageView.tintColor = oneHandedActive ? [UIColor blue_1] : [UIColor yyi_textColor];
    cell.titleLabel.textColor = oneHandedActive ? [UIColor blue_1] : [UIColor yyi_colorWithLightHexString:@"#878787" darkHexString:@"#A7A7AD"];

    return cell;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return _pageCount * kNumberForPage;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    return CGSizeMake(CGRectGetWidth(collectionView.frame)/4, CGRectGetHeight(collectionView.frame)/2);
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row >= _dataArray.count) {
        return;
    }
    YYIKeyboardSettingModel *model = _dataArray[indexPath.row];
    [self.delegate operationView:self shouldDoAction:model.operation];
}
- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    NSInteger index = (NSInteger) scrollView.contentOffset.x / CGRectGetWidth(scrollView.bounds);
    _pageControl.currentPage = index;
}

@end




