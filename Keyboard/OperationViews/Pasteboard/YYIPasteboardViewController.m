//
//  YYIPasteboardViewController.m
//  Keyboard
//
//

#import "YYIPasteboardViewController.h"
#import "YYILocalStorageManager.h"
#import "UIColor+YYIColor.h"
#import "UIColor+YYIColorStandard.h"
#import "YYIPasteboardCell.h"
#import "YYIPasteboardStorageModel.h"
#import "YYIEmptyView.h"
#import "YYIPasteboardMonitor.h"
#import "UIResponder+OpenURL.h"

@interface YYIPasteboardViewController ()<UITableViewDataSource, UITableViewDelegate> {
    NSMutableArray <YYIPasteboardStorageModel *> *_dataArray;
    BOOL _isEditing;
    NSMutableSet *_selectedContent;


}
@property (nonatomic, assign, readonly) BOOL isSelectAll;
@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet UIButton *delButton;
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;
@property (weak, nonatomic) IBOutlet UILabel *numberLabel;
@property (weak, nonatomic) IBOutlet UIButton *selectedAllButton;
@property (weak, nonatomic) IBOutlet UIButton *backButton;
@property (weak, nonatomic) IBOutlet UIView *headerView;

@property (nonatomic, strong) YYIEmptyView *emptyView;
@property (nonatomic, weak) UIView *confirmMask;
@end

@implementation YYIPasteboardViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    _selectedContent = [NSMutableSet set];

    UIColor *backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    self.view.backgroundColor = backgroundColor;
    _headerView.backgroundColor = backgroundColor;
    _tableView.backgroundColor = [UIColor yyi_grayColor];
    _titleLabel.textColor = [UIColor yyi_textColor];
    _numberLabel.textColor = [UIColor yyi_textColor];
    [_selectedAllButton setTitleColor:[UIColor blue_1] forState:UIControlStateNormal];
    [_selectedAllButton setTitleColor:[[UIColor blue_1] colorWithAlphaComponent:0.4] forState:UIControlStateDisabled];
    UIImage *backImage = [[UIImage imageNamed:@"ic_menu_back"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [_backButton setImage:backImage forState:UIControlStateNormal];
    _backButton.tintColor = [UIColor yyi_textColor];
    [_tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYIPasteboardCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"cell"];
    _tableView.rowHeight = UITableViewAutomaticDimension;
    UIImage *deleteImage = [[UIImage imageNamed:@"ic_menu_delete"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [_delButton setImage:deleteImage forState:UIControlStateNormal];
    _delButton.tintColor = [UIColor blue_1];
    [[YYIPasteboardMonitor share] syncPasteboardIfNeeded];
    [self reloadData];
}

- (CGFloat)topOffset {
    return kTopTipbarHeight;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.emptyView.frame = self.tableView.frame;
}

#pragma mark - Actions

- (IBAction)shouldBack:(id)sender {
    if (_isEditing) {
        [self endEditing];
        [self reloadData];
    } else {
        // 左上角返回统一回到输入键盘，不再退回设置面板
        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
    }
}

- (IBAction)shouldBeginEdit:(UIButton *)sender {
    if (_isEditing) {
        [self changeSelectedAllStatus];
        return;
    }
    
    [self beginEditing];
}

- (void)beginEditing {
    _delButton.enabled = NO;
    _numberLabel.hidden = YES;
    _isEditing = YES;
    _titleLabel.text = @"";
    
    [_selectedAllButton setTitle:@"全选" forState:UIControlStateNormal];
    _delButton.hidden = !_isEditing;
    
    self.tableView.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    [self reloadData];
}

- (void)endEditing {
    _isEditing = NO;
    [_selectedContent removeAllObjects];
    
    _titleLabel.text = @"剪贴板";
    [_selectedAllButton setTitle:@"整理" forState:UIControlStateNormal];
    _delButton.hidden = YES;
    _numberLabel.hidden = NO;
    self.tableView.backgroundColor = [UIColor yyi_grayColor];
}

- (void)changeSelectedAllStatus {

    if (!self.isSelectAll) {
        for (YYIPasteboardStorageModel *model in _dataArray) {
            [_selectedContent addObject:model.content];
        }

    } else {
        [_selectedContent removeAllObjects];
    }

    [_selectedAllButton setTitle:self.isSelectAll ? @"取消全选" : @"全选" forState:UIControlStateNormal];
    [self.tableView reloadData];
    _delButton.enabled = self.isSelectAll;
}

- (IBAction)deleteSelected {
    if (_selectedContent.count == 0 || self.confirmMask) {
        return;
    }
    // 键盘扩展里禁用 UIAlertController，iOS 27 会直接断言崩溃，这里自绘确认层
    UIView *mask = [[UIView alloc] initWithFrame:self.view.bounds];
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.35];
    mask.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.confirmMask = mask;

    UIView *card = [[UIView alloc] init];
    card.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#2C2C2E"];
    card.layer.cornerRadius = 10;
    card.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *label = [[UILabel alloc] init];
    label.text = [NSString stringWithFormat:@"确定删除剪贴板 %lu 条内容？", (unsigned long)_selectedContent.count];
    label.font = [UIFont systemFontOfSize:15];
    label.textColor = [UIColor yyi_textColor];
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 2;
    label.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *separator = [[UIView alloc] init];
    separator.backgroundColor = [UIColor yyi_colorWithLightColor:[UIColor colorWithWhite:0 alpha:0.1] darkColor:[UIColor colorWithWhite:1 alpha:0.15]];
    separator.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *cancelButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancelButton setTitle:@"取消" forState:UIControlStateNormal];
    cancelButton.titleLabel.font = [UIFont systemFontOfSize:16];
    [cancelButton setTitleColor:[UIColor yyi_colorWithLightHexString:@"#666666" darkHexString:@"#A7A7AD"] forState:UIControlStateNormal];
    [cancelButton addTarget:self action:@selector(cancelDelete:) forControlEvents:UIControlEventTouchUpInside];
    cancelButton.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *confirmButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [confirmButton setTitle:@"删除" forState:UIControlStateNormal];
    confirmButton.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [confirmButton setTitleColor:[UIColor yyi_colorWithLightHexString:@"#D93333" darkHexString:@"#FF6961"] forState:UIControlStateNormal];
    [confirmButton addTarget:self action:@selector(confirmDelete:) forControlEvents:UIControlEventTouchUpInside];
    confirmButton.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *divider = [[UIView alloc] init];
    divider.backgroundColor = [UIColor yyi_colorWithLightColor:[UIColor colorWithWhite:0 alpha:0.1] darkColor:[UIColor colorWithWhite:1 alpha:0.15]];
    divider.translatesAutoresizingMaskIntoConstraints = NO;

    [card addSubview:label];
    [card addSubview:separator];
    [card addSubview:cancelButton];
    [card addSubview:confirmButton];
    [card addSubview:divider];
    [mask addSubview:card];
    [self.view addSubview:mask];

    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:mask.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:mask.centerYAnchor],
        [card.widthAnchor constraintEqualToConstant:260],
        [card.widthAnchor constraintLessThanOrEqualToAnchor:mask.widthAnchor constant:-32],

        [label.topAnchor constraintEqualToAnchor:card.topAnchor constant:18],
        [label.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [label.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],

        [separator.topAnchor constraintEqualToAnchor:label.bottomAnchor constant:16],
        [separator.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [separator.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [separator.heightAnchor constraintEqualToConstant:0.5],

        [cancelButton.topAnchor constraintEqualToAnchor:separator.bottomAnchor],
        [cancelButton.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [cancelButton.heightAnchor constraintEqualToConstant:44],
        [cancelButton.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],

        [confirmButton.topAnchor constraintEqualToAnchor:separator.bottomAnchor],
        [confirmButton.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [confirmButton.heightAnchor constraintEqualToConstant:44],
        [confirmButton.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [confirmButton.widthAnchor constraintEqualToAnchor:cancelButton.widthAnchor],

        [divider.topAnchor constraintEqualToAnchor:separator.bottomAnchor],
        [divider.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [divider.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [divider.widthAnchor constraintEqualToConstant:0.5],

        [cancelButton.trailingAnchor constraintEqualToAnchor:divider.leadingAnchor],
        [confirmButton.leadingAnchor constraintEqualToAnchor:divider.trailingAnchor],
    ]];
}

- (void)cancelDelete:(UIButton *)sender {
    [self.confirmMask removeFromSuperview];
    self.confirmMask = nil;
}

- (void)confirmDelete:(UIButton *)sender {
    [self.confirmMask removeFromSuperview];
    self.confirmMask = nil;
    [[YYILocalStorageManager share] deletePasteboardHistory:[_selectedContent allObjects]];
    _delButton.enabled = NO;
    [_selectedContent removeAllObjects];
    [self reloadData];
}

- (void)reloadData {
    NSArray *array = [[YYILocalStorageManager share] queryPasteboardHistory];

    self->_dataArray = [NSMutableArray arrayWithArray:array];
    self.numberLabel.text = [NSString stringWithFormat:@"(%td/%td)", array.count, kYYIMaxHistoryCount];
    if (array.count == 0) {
        [self endEditing];
    }
    if (self->_isEditing) {
        [self.selectedAllButton setTitle:self.isSelectAll ? @"取消全选" : @"全选" forState:UIControlStateNormal];
    }
    [self.tableView reloadData];

    _selectedAllButton.enabled = _dataArray.count > 0;
    if (_dataArray.count == 0) {

        [self.view addSubview:self.emptyView];

    } else {
        [_emptyView removeFromSuperview];
    }

}

#pragma mark - delegate
#pragma mark ---UITableView
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIPasteboardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell" forIndexPath:indexPath];
    YYIPasteboardStorageModel *model = _dataArray[indexPath.row];
    cell.contentLabel.text = model.content;
    NSString *imageName = [_selectedContent containsObject:model.content] ? @"yyi_check" : @"yyi_uncheck";
    cell.checkImageView.image = [UIImage imageNamed:imageName];
    cell.isEditing = _isEditing;

    return cell;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _dataArray.count;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (_isEditing) {
        NSString *content = _dataArray[indexPath.row].content;
        if (content == nil) {
            return;
        }
        if ([_selectedContent containsObject:content]) {
            [_selectedContent removeObject:content];
        } else {
            [_selectedContent addObject:content];
        }
        [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
        _delButton.enabled = _selectedContent.count > 0;
        [_selectedAllButton setTitle:self.isSelectAll ? @"取消全选" : @"全选" forState:UIControlStateNormal];
    } else {
        if ([self.delegate respondsToSelector:@selector(operationView:confirmText:)]) {
            [self.delegate operationView:self confirmText:_dataArray[indexPath.row].content];
        }
    }

}

#pragma mark - setter && getter
- (BOOL)isSelectAll {
    return _dataArray.count > 0 && _selectedContent.count == _dataArray.count;
}

- (YYIEmptyView *)emptyView {
    if (!_emptyView) {
        _emptyView = [YYIEmptyView emptyViewWithImage:[UIImage imageNamed:@"yyi_empty_pasteboard"] message:@"剪贴板为空"];
    }
    return _emptyView;
}

@end




