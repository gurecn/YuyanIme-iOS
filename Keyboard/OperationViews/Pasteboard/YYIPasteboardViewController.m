//
//  YYIPasteboardViewController.m
//  Keyboard
//
//

#import "YYIPasteboardViewController.h"
#import "YYILocalStorageManager.h"
#import "UIColor+YYIColor.h"
#import "YYIPasteboardCell.h"
#import "YYIPasteboardStorageModel.h"
#import "YYIEmptyView.h"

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

@property (nonatomic, strong) YYIEmptyView *emptyView;
@end

@implementation YYIPasteboardViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    _selectedContent = [NSMutableSet set];

    _tableView.backgroundColor = [UIColor yyi_grayColor];
    [_tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYIPasteboardCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"cell"];
    _tableView.rowHeight = UITableViewAutomaticDimension;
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

        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationSetting];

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
    
    self.tableView.backgroundColor = [UIColor whiteColor];
    [self reloadData];
}

- (void)endEditing {
    _isEditing = NO;
    [_selectedContent removeAllObjects];
    
    _titleLabel.text = @"剪贴板";
    [_selectedAllButton setTitle:@"整理" forState:UIControlStateNormal];
    _delButton.hidden = YES;
    _numberLabel.hidden = NO;
    self.tableView.backgroundColor = [UIColor yyi_colorWithHexString:@"#F7F7F7"];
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

    NSString *title = [NSString stringWithFormat:@"您确定删除剪贴板%td条内容吗", _selectedContent.count];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        [[YYILocalStorageManager share] deletePasteboardHistory:[self->_selectedContent allObjects]];
        self.delButton.enabled = NO;
        [self->_selectedContent removeAllObjects];
        [self reloadData];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];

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




