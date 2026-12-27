//
//  YYIExportUserDataVC.m
//  YYIKeyboard
//

#import "YYIExportUserDataVC.h"
#import "YYIPrivacySettingVC.h"
#import "YYIUserDataBackupManager.h"
#import "UIColor+YYIColor.h"

@interface YYIExportUserDataVC () <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, copy) NSArray<NSNumber *> *modules;
@property (nonatomic, strong) NSMutableSet<NSNumber *> *selectedModules;
@property (nonatomic, strong) UIView *loadingView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong, nullable) NSURL *exportTempDirectory;
@end

@implementation YYIExportUserDataVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"导出用户数据";
    self.view.backgroundColor = [UIColor yyi_pageBackgroundColor];
    self.modules = [YYIUserDataBackupManager allModules];
    NSMutableSet<NSNumber *> *selected = [NSMutableSet set];
    BOOL fullAccess = [YYIUserDataBackupManager hasBackupFullAccess];
    for (NSNumber *module in [YYIUserDataBackupManager defaultExportModules]) {
        if (fullAccess || ![YYIUserDataBackupManager requiresFullAccessForModule:(YYIBackupModule)module.integerValue]) {
            [selected addObject:module];
        }
    }
    self.selectedModules = selected;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"导出"
                                                                              style:UIBarButtonItemStyleDone
                                                                             target:self
                                                                             action:@selector(exportTapped)];

    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _tableView.translatesAutoresizingMaskIntoConstraints = NO;
    _tableView.backgroundColor = [UIColor yyi_pageBackgroundColor];
    _tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    _tableView.contentInset = UIEdgeInsetsMake(10, 0, 0, 0);
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.rowHeight = UITableViewAutomaticDimension;
    _tableView.estimatedRowHeight = 72;
    [_tableView registerClass:[YYIPrivacySettingCell class] forCellReuseIdentifier:@"moduleCell"];
    [self.view addSubview:_tableView];

    [NSLayoutConstraint activateConstraints:@[
        [_tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    [self setupLoadingView];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_tableView reloadData];
}

- (void)setupLoadingView {
    _loadingView = [[UIView alloc] init];
    _loadingView.translatesAutoresizingMaskIntoConstraints = NO;
    _loadingView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.15];
    _loadingView.hidden = YES;
    [self.view addSubview:_loadingView];

    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor yyi_cardBackgroundColor];
    card.layer.cornerRadius = 12;
    [_loadingView addSubview:card];

    _spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _spinner.translatesAutoresizingMaskIntoConstraints = NO;
    _spinner.color = [UIColor yyi_detailColor];
    [card addSubview:_spinner];

    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor yyi_textColor];
    label.text = @"正在打包…";
    [card addSubview:label];

    [NSLayoutConstraint activateConstraints:@[
        [_loadingView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_loadingView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_loadingView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_loadingView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [card.centerXAnchor constraintEqualToAnchor:_loadingView.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:_loadingView.centerYAnchor],
        [card.widthAnchor constraintEqualToConstant:140],
        [_spinner.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [_spinner.topAnchor constraintEqualToAnchor:card.topAnchor constant:18],
        [label.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [label.topAnchor constraintEqualToAnchor:_spinner.bottomAnchor constant:10],
        [label.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16],
    ]];
}

- (void)setLoading:(BOOL)loading {
    _loadingView.hidden = !loading;
    if (loading) {
        [_spinner startAnimating];
    } else {
        [_spinner stopAnimating];
    }
}

#pragma mark - UITableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.modules.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIPrivacySettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"moduleCell" forIndexPath:indexPath];
    YYIBackupModule module = (YYIBackupModule)self.modules[indexPath.row].integerValue;
    BOOL restricted = ![YYIUserDataBackupManager hasBackupFullAccess] &&
                      [YYIUserDataBackupManager requiresFullAccessForModule:module];
    BOOL selected = !restricted && [self.selectedModules containsObject:@(module)];
    NSString *detail = [YYIUserDataBackupManager detailForModule:module];
    if (restricted) {
        detail = [detail stringByAppendingFormat:@"\n%@", [YYIUserDataBackupManager fullAccessRequiredReason]];
    }
    [cell configureWithTitle:[YYIUserDataBackupManager titleForModule:module]
                      detail:detail
               accessoryType:selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone
                     enabled:!restricted];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSNumber *module = self.modules[indexPath.row];
    if (![YYIUserDataBackupManager hasBackupFullAccess] &&
        [YYIUserDataBackupManager requiresFullAccessForModule:(YYIBackupModule)module.integerValue]) {
        [self showAlertWithTitle:@"暂不可用" message:[YYIUserDataBackupManager fullAccessRequiredReason]];
        return;
    }
    if ([self.selectedModules containsObject:module]) {
        [self.selectedModules removeObject:module];
    } else {
        [self.selectedModules addObject:module];
    }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    UILabel *label = [[UILabel alloc] init];
    label.numberOfLines = 0;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor yyi_detailColor];
    label.text = [self footerText];

    UIView *view = [[UIView alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [view addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.topAnchor constraintEqualToAnchor:view.topAnchor constant:8],
        [label.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [label.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [label.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-8],
    ]];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    CGRect rect = [[self footerText] boundingRectWithSize:CGSizeMake(CGRectGetWidth(tableView.bounds) - 32, CGFLOAT_MAX)
                                                  options:NSStringDrawingUsesLineFragmentOrigin
                                               attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:13]}
                                                  context:nil];
    return ceil(CGRectGetHeight(rect)) + 16;
}

- (NSString *)footerText {
    NSString *text = @"系统词库、opencc 与应用资源不会打包进备份。\n导出常用语与自造词前请先收起键盘；键盘菜单定制不在备份范围内。";
    if (![YYIUserDataBackupManager hasBackupFullAccess]) {
        text = [text stringByAppendingFormat:@"\n未开启完全访问：常用语、自造词、键盘布局与剪贴板不可导出；%@。",
                [YYIUserDataBackupManager fullAccessRequiredReason]];
    }
    return text;
}

#pragma mark - Export

- (void)exportTapped {
    if (self.selectedModules.count == 0) {
        [self showAlertWithTitle:@"请至少选择一项" message:nil];
        return;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *directory = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:
                                                     [NSString stringWithFormat:@"YYIUserDataBackup-%@", NSUUID.UUID.UUIDString]]
                                  isDirectory:YES];
    if (![fm createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil]) {
        [self showAlertWithTitle:@"导出失败" message:@"无法创建临时目录"];
        return;
    }
    NSURL *fileURL = [directory URLByAppendingPathComponent:[YYIUserDataBackupManager exportFileNameForDate:[NSDate date]]];
    NSSet<NSNumber *> *modules = [self.selectedModules copy];

    self.navigationItem.rightBarButtonItem.enabled = NO;
    [self setLoading:YES];

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSError *error = nil;
        BOOL success = [YYIUserDataBackupManager exportToURL:fileURL modules:modules error:&error];
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            [strongSelf setLoading:NO];
            strongSelf.navigationItem.rightBarButtonItem.enabled = YES;
            if (!success) {
                [fm removeItemAtURL:directory error:nil];
                [strongSelf showAlertWithTitle:@"导出失败" message:error.localizedDescription ?: @"请重试"];
                return;
            }
            strongSelf.exportTempDirectory = directory;
            [strongSelf presentExportPickerForURL:fileURL];
        });
    });
}

- (void)presentExportPickerForURL:(NSURL *)fileURL {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForExportingURLs:@[fileURL] asCopy:YES];
    picker.delegate = self;
    picker.modalPresentationStyle = UIModalPresentationFormSheet;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)cleanupExportTempDirectory {
    if (self.exportTempDirectory) {
        [[NSFileManager defaultManager] removeItemAtURL:self.exportTempDirectory error:nil];
        self.exportTempDirectory = nil;
    }
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    [self cleanupExportTempDirectory];
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    [self cleanupExportTempDirectory];
}

- (void)showAlertWithTitle:(NSString *)title message:(nullable NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
