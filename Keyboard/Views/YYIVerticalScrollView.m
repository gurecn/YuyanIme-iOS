//
//  YYIVerticalScrollView.m
//  Keyboard
//
//

#import "YYIVerticalScrollView.h"
#import "UIColor+YYIColor.h"
#import "YYIVerticalScrollViewCell.h"
#import "UIScrollView+YYIScrollEdgeEffect.h"

@interface YYIVerticalScrollView ()<UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation YYIVerticalScrollView
#pragma mark - overwrite
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.tableView.frame = self.bounds;
    [self.tableView yyi_disableTopScrollEdgeEffect];
}

#pragma mark - UIs
- (void)setupUI {
    if (_rowHeight == 0) {
        _rowHeight = 44;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [self addSubview:self.tableView];
    });
}

#pragma mark - Actions
- (void)reloadData {
    [_tableView reloadData];
}
#pragma mark - delegate
#pragma mark ---UITableView
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIVerticalScrollViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell" forIndexPath:indexPath];
    cell.titleLabel.text = [self.delegate verticalScrollView:self textAtIndex:indexPath.row];
    if (_fontSize > 0) {
        cell.titleLabel.font = [UIFont systemFontOfSize:_fontSize];
        cell.titleLabel.adjustsFontSizeToFitWidth = YES;
        cell.titleLabel.minimumScaleFactor = 0.6;
    }
    return cell;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.delegate verticalScrollViewNumerOfItem:self];
}
- (BOOL)tableView:(UITableView *)tableView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([self.delegate respondsToSelector:@selector(verticalScrollView:shouldHighlightRowAtIndexPath:)]) {
        return [self.delegate verticalScrollView:self shouldHighlightRowAtIndexPath:indexPath];
    }
    return YES;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [self.delegate verticalScrollView:self didSelectedAtIndex:indexPath.row];
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return MAX(0, self.rowHeight);
}

#pragma mark - setter && getter
- (UITableView *)tableView {
    if (!_tableView) {
        _tableView = [[UITableView alloc] initWithFrame:self.bounds style:UITableViewStylePlain];
        _tableView.dataSource = self;
        _tableView.delegate = self;
        [_tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYIVerticalScrollViewCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"cell"];
        _tableView.separatorInset = UIEdgeInsetsZero;
        _tableView.layer.cornerRadius = 6;
        _tableView.separatorColor = [UIColor yyi_colorWithLightHexString:@"#DDE4ED" darkHexString:@"#3A3A3C"];
        _tableView.backgroundColor = [UIColor clearColor];
    }
    return _tableView;
}

- (void)setData:(NSArray<NSString *> *)data {
    _data = [data copy];
    [self.tableView reloadData];
}

- (void)setRowHeight:(CGFloat)rowHeight {
    _rowHeight = rowHeight;
    [self.tableView reloadData];
}
- (void)setSeparatorColor:(UIColor *)separatorColor {
    _separatorColor = separatorColor;
    self.tableView.separatorColor = _separatorColor;
}
- (void)setSeparatorInset:(UIEdgeInsets)separatorInset {
    _separatorInset = separatorInset;
    self.tableView.separatorInset = _separatorInset;
}
@end




