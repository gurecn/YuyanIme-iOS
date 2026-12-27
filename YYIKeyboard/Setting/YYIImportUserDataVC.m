//
//  YYIImportUserDataVC.m
//  YYIKeyboard
//

#import "YYIImportUserDataVC.h"
#import "YYIPrivacySettingVC.h"
#import "YYIUserDataBackupManager.h"
#import "YYILocalStorageManager.h"
#import "UIColor+YYIColor.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface YYIImportUserDataVC () <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *emptyView;
@property (nonatomic, strong) UIButton *emptySelectButton;
@property (nonatomic, strong, nullable) YYIBackupImportSession *session;
@property (nonatomic, strong) NSMutableSet<NSNumber *> *selectedModules;
@property (nonatomic, assign) YYIImportMode importMode;
@property (nonatomic, copy) NSString *backupFileName;
@property (nonatomic, strong) UIView *loadingView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *loadingLabel;
@property (nonatomic, strong, nullable) NSURL *importTempDirectory;
@property (nonatomic, assign) BOOL didAutoPresentPicker;
@property (nonatomic, assign) BOOL busy;
@end

@implementation YYIImportUserDataVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"导入用户数据";
    self.view.backgroundColor = [UIColor yyi_pageBackgroundColor];
    self.selectedModules = [NSMutableSet set];
    self.importMode = YYIImportModeMerge;

    UIBarButtonItem *rightItem = [[UIBarButtonItem alloc] initWithTitle:@"选择文件"
                                                                  style:UIBarButtonItemStyleDone
                                                                 target:self
                                                                 action:@selector(rightButtonTapped)];
    self.navigationItem.rightBarButtonItem = rightItem;

    [self setupTableView];
    [self setupEmptyView];
    [self setupLoadingView];
    [self updateContentState];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!self.didAutoPresentPicker && !self.session) {
        self.didAutoPresentPicker = YES;
        [self presentImportPicker];
    }
}

- (void)dealloc {
    if (_importTempDirectory) {
        [[NSFileManager defaultManager] removeItemAtURL:_importTempDirectory error:nil];
    }
}

#pragma mark - UI

- (void)setupTableView {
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
}

- (void)setupEmptyView {
    _emptyView = [[UIView alloc] init];
    _emptyView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_emptyView];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    titleLabel.textColor = [UIColor yyi_textColor];
    titleLabel.text = @"选择备份文件";
    titleLabel.textAlignment = NSTextAlignmentCenter;
    [_emptyView addSubview:titleLabel];

    UILabel *detailLabel = [[UILabel alloc] init];
    detailLabel.translatesAutoresizingMaskIntoConstraints = NO;
    detailLabel.font = [UIFont systemFontOfSize:13];
    detailLabel.textColor = [UIColor yyi_detailColor];
    detailLabel.numberOfLines = 0;
    detailLabel.textAlignment = NSTextAlignmentCenter;
    detailLabel.text = @"请选择由语燕导出的 .zip 备份文件，\n导入前可选择模块与合并 / 覆盖方式。";
    [_emptyView addSubview:detailLabel];

    _emptySelectButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _emptySelectButton.translatesAutoresizingMaskIntoConstraints = NO;
    [_emptySelectButton setTitle:@"选择备份文件" forState:UIControlStateNormal];
    _emptySelectButton.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    _emptySelectButton.backgroundColor = [UIColor yyi_cardBackgroundColor];
    _emptySelectButton.layer.cornerRadius = 10;
    [_emptySelectButton addTarget:self action:@selector(presentImportPicker) forControlEvents:UIControlEventTouchUpInside];
    [_emptyView addSubview:_emptySelectButton];

    [NSLayoutConstraint activateConstraints:@[
        [_emptyView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_emptyView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_emptyView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_emptyView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [titleLabel.centerYAnchor constraintEqualToAnchor:_emptyView.centerYAnchor constant:-80],
        [titleLabel.leadingAnchor constraintEqualToAnchor:_emptyView.leadingAnchor constant:24],
        [titleLabel.trailingAnchor constraintEqualToAnchor:_emptyView.trailingAnchor constant:-24],

        [detailLabel.topAnchor constraintEqualToAnchor:titleLabel.bottomAnchor constant:10],
        [detailLabel.leadingAnchor constraintEqualToAnchor:_emptyView.leadingAnchor constant:24],
        [detailLabel.trailingAnchor constraintEqualToAnchor:_emptyView.trailingAnchor constant:-24],

        [_emptySelectButton.topAnchor constraintEqualToAnchor:detailLabel.bottomAnchor constant:24],
        [_emptySelectButton.centerXAnchor constraintEqualToAnchor:_emptyView.centerXAnchor],
        [_emptySelectButton.widthAnchor constraintGreaterThanOrEqualToConstant:160],
        [_emptySelectButton.heightAnchor constraintEqualToConstant:44],
    ]];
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

    _loadingLabel = [[UILabel alloc] init];
    _loadingLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _loadingLabel.font = [UIFont systemFontOfSize:13];
    _loadingLabel.textColor = [UIColor yyi_textColor];
    _loadingLabel.text = @"正在读取备份…";
    [card addSubview:_loadingLabel];

    [NSLayoutConstraint activateConstraints:@[
        [_loadingView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_loadingView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_loadingView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_loadingView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [card.centerXAnchor constraintEqualToAnchor:_loadingView.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:_loadingView.centerYAnchor],
        [card.widthAnchor constraintGreaterThanOrEqualToConstant:140],
        [_spinner.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [_spinner.topAnchor constraintEqualToAnchor:card.topAnchor constant:18],
        [_loadingLabel.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [_loadingLabel.topAnchor constraintEqualToAnchor:_spinner.bottomAnchor constant:10],
        [_loadingLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:card.leadingAnchor constant:20],
        [_loadingLabel.trailingAnchor constraintLessThanOrEqualToAnchor:card.trailingAnchor constant:-20],
        [_loadingLabel.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16],
    ]];
}

- (void)setLoading:(BOOL)loading text:(NSString *)text {
    if (text.length > 0) {
        _loadingLabel.text = text;
    }
    _loadingView.hidden = !loading;
    if (loading) {
        [_spinner startAnimating];
    } else {
        [_spinner stopAnimating];
    }
}

- (void)updateContentState {
    BOOL hasSession = self.session != nil;
    self.tableView.hidden = !hasSession;
    self.emptyView.hidden = hasSession;
    if (!self.busy) {
        self.navigationItem.rightBarButtonItem.title = hasSession ? @"导入" : @"选择文件";
        self.navigationItem.rightBarButtonItem.enabled = YES;
    }
    [self.tableView reloadData];
}

#pragma mark - 文件选择与解析

- (void)rightButtonTapped {
    if (self.busy) {
        return;
    }
    if (self.session) {
        [self confirmAndStartImport];
    } else {
        [self presentImportPicker];
    }
}

- (void)presentImportPicker {
    if (self.busy) {
        return;
    }
    UIDocumentPickerViewController *picker =
        [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeZIP] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    picker.modalPresentationStyle = UIModalPresentationFormSheet;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) {
        return;
    }
    if (![[url.pathExtension lowercaseString] isEqualToString:@"zip"]) {
        [self showAlertWithTitle:@"无法导入" message:@"请选择语燕导出的 .zip 备份文件。"];
        return;
    }
    NSString *originalName = url.lastPathComponent ?: @"备份文件.zip";
    [self inspectArchiveAtURL:url originalName:originalName];
}

- (void)inspectArchiveAtURL:(NSURL *)url originalName:(NSString *)originalName {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *directory = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:
                                                     [NSString stringWithFormat:@"YYIUserDataImport-%@", NSUUID.UUID.UUIDString]]
                                  isDirectory:YES];
    if (![fm createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil]) {
        [self showAlertWithTitle:@"无法读取备份" message:@"无法创建临时目录"];
        return;
    }
    NSURL *localURL = [directory URLByAppendingPathComponent:@"backup.zip"];
    self.busy = YES;
    self.navigationItem.rightBarButtonItem.enabled = NO;
    self.emptySelectButton.enabled = NO;
    [self setLoading:YES text:@"正在读取备份…"];

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        BOOL accessing = [url startAccessingSecurityScopedResource];
        NSError *copyError = nil;
        BOOL copied = [fm copyItemAtURL:url toURL:localURL error:&copyError];
        if (accessing) {
            [url stopAccessingSecurityScopedResource];
        }
        NSError *inspectError = nil;
        YYIBackupImportSession *session = nil;
        if (copied) {
            session = [YYIBackupImportSession inspectURL:localURL error:&inspectError];
        } else {
            NSString *message = [NSString stringWithFormat:@"复制备份文件失败：%@",
                                 copyError.localizedDescription ?: @"未知错误"];
            inspectError = [NSError errorWithDomain:YYIBackupErrorDomain
                                               code:YYIBackupErrorReadFailed
                                           userInfo:@{NSLocalizedDescriptionKey: message}];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                [fm removeItemAtURL:directory error:nil];
                return;
            }
            strongSelf.busy = NO;
            [strongSelf setLoading:NO text:@""];
            strongSelf.emptySelectButton.enabled = YES;
            if (!session) {
                [fm removeItemAtURL:directory error:nil];
                strongSelf.navigationItem.rightBarButtonItem.enabled = YES;
                [strongSelf showAlertWithTitle:@"无法读取备份"
                                       message:inspectError.localizedDescription ?: @"请确认选择的是正确的备份文件。"];
                return;
            }
            if (strongSelf.importTempDirectory && strongSelf.importTempDirectory != directory) {
                [fm removeItemAtURL:strongSelf.importTempDirectory error:nil];
            }
            strongSelf.importTempDirectory = directory;
            strongSelf.backupFileName = originalName;
            strongSelf.session = session;
            NSMutableSet<NSNumber *> *selected = [NSMutableSet set];
            NSArray<NSNumber *> *defaults = [YYIUserDataBackupManager defaultImportModules];
            BOOL fullAccess = [YYIUserDataBackupManager hasBackupFullAccess];
            for (NSNumber *module in session.availableModules) {
                if (![defaults containsObject:module]) {
                    continue;
                }
                if (fullAccess || ![YYIUserDataBackupManager requiresFullAccessForModule:(YYIBackupModule)module.integerValue]) {
                    [selected addObject:module];
                }
            }
            strongSelf.selectedModules = selected;
            strongSelf.importMode = YYIImportModeMerge;
            [strongSelf updateContentState];
        });
    });
}

- (void)cleanupImportTempDirectory {
    if (self.importTempDirectory) {
        [[NSFileManager defaultManager] removeItemAtURL:self.importTempDirectory error:nil];
        self.importTempDirectory = nil;
    }
}

#pragma mark - 导入

- (void)confirmAndStartImport {
    if (!self.session || self.busy) {
        return;
    }
    if (self.selectedModules.count == 0) {
        [self showAlertWithTitle:@"请至少选择一项" message:@"请勾选要导入的数据模块。"];
        return;
    }
    if (self.importMode == YYIImportModeOverwrite) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"确认覆盖导入"
                                                                       message:@"覆盖导入会先清空本机所选模块的原有数据，再写入备份内容，是否继续？"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        __weak typeof(self) weakSelf = self;
        [alert addAction:[UIAlertAction actionWithTitle:@"覆盖导入"
                                                  style:UIAlertActionStyleDestructive
                                                handler:^(UIAlertAction *action) {
            [weakSelf performImport];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    [self performImport];
}

- (void)performImport {
    YYIBackupImportSession *session = self.session;
    if (!session || self.busy) {
        return;
    }
    NSSet<NSNumber *> *modules = [self.selectedModules copy];
    if (modules.count == 0) {
        [self showAlertWithTitle:@"请至少选择一项" message:@"请勾选要导入的数据模块。"];
        return;
    }
    YYIImportMode mode = self.importMode;
    self.busy = YES;
    self.navigationItem.rightBarButtonItem.enabled = NO;
    self.emptySelectButton.enabled = NO;
    [self setLoading:YES text:@"正在导入…"];

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSError *error = nil;
        BOOL success = [session importModules:modules mode:mode error:&error];
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            strongSelf.busy = NO;
            [strongSelf setLoading:NO text:@""];
            strongSelf.emptySelectButton.enabled = YES;
            if (!success) {
                strongSelf.navigationItem.rightBarButtonItem.enabled = YES;
                [strongSelf showAlertWithTitle:@"导入失败"
                                       message:error.localizedDescription ?: @"请重试"];
                return;
            }
            [[YYILocalStorageManager share] reloadUserDefaults];
            [strongSelf cleanupImportTempDirectory];
            strongSelf.navigationItem.rightBarButtonItem.enabled = NO;
            NSString *message = [strongSelf successMessageForModules:modules];
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"导入完成"
                                                                           message:message
                                                                    preferredStyle:UIAlertControllerStyleAlert];
            __weak typeof(strongSelf) weakMe = strongSelf;
            [alert addAction:[UIAlertAction actionWithTitle:@"好"
                                                      style:UIAlertActionStyleDefault
                                                    handler:^(UIAlertAction *action) {
                [weakMe.navigationController popViewControllerAnimated:YES];
            }]];
            [strongSelf presentViewController:alert animated:YES completion:nil];
        });
    });
}

- (NSString *)successMessageForModules:(NSSet<NSNumber *> *)modules {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    BOOL hasSettings = [modules containsObject:@(YYIBackupModuleSettings)];
    BOOL hasPhrases = [modules containsObject:@(YYIBackupModulePhrases)];
    BOOL hasUserDict = [modules containsObject:@(YYIBackupModuleUserDict)];
    BOOL hasKeyboardLayout = [modules containsObject:@(YYIBackupModuleKeyboardLayout)];
    BOOL hasClipboard = [modules containsObject:@(YYIBackupModuleClipboard)];
    if (hasSettings) {
        [parts addObject:@"设置已立即生效。"];
    }
    if (hasKeyboardLayout) {
        [parts addObject:@"键盘布局与大小已保存，键盘下次弹出时生效。"];
    }
    if (hasClipboard) {
        [parts addObject:@"剪贴板历史已立即导入。"];
    }
    if (hasPhrases && hasUserDict) {
        [parts addObject:@"常用语与自造词将在键盘下次弹出时加载。"];
    } else if (hasPhrases) {
        [parts addObject:@"常用语将在键盘下次弹出时加载。"];
    } else if (hasUserDict) {
        [parts addObject:@"自造词将在键盘下次弹出时加载。"];
    }
    if (parts.count == 0) {
        return @"导入完成。";
    }
    return [parts componentsJoinedByString:@"\n"];
}

#pragma mark - UITableView

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.session ? 3 : 0;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) {
        return self.session.availableModules.count;
    }
    if (section == 1) {
        return 2;
    }
    return 1;
}

- (nullable NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) {
        return @"选择要导入的模块";
    }
    if (section == 1) {
        return @"导入方式";
    }
    return @"备份文件";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIPrivacySettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"moduleCell" forIndexPath:indexPath];
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if (indexPath.section == 0) {
        NSNumber *number = self.session.availableModules[indexPath.row];
        YYIBackupModule module = (YYIBackupModule)number.integerValue;
        BOOL restricted = ![YYIUserDataBackupManager hasBackupFullAccess] &&
                          [YYIUserDataBackupManager requiresFullAccessForModule:module];
        BOOL selected = !restricted && [self.selectedModules containsObject:number];
        NSInteger count = [self.session entryCountForModule:module];
        NSString *detail = [NSString stringWithFormat:@"%@ · %ld 项",
                            [YYIUserDataBackupManager detailForModule:module], (long)count];
        if (restricted) {
            detail = [detail stringByAppendingFormat:@"\n%@", [YYIUserDataBackupManager fullAccessRequiredReason]];
        }
        [cell configureWithTitle:[YYIUserDataBackupManager titleForModule:module]
                          detail:detail
                   accessoryType:selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone
                         enabled:!restricted];
    } else if (indexPath.section == 1) {
        YYIImportMode mode = indexPath.row == 0 ? YYIImportModeMerge : YYIImportModeOverwrite;
        BOOL selected = self.importMode == mode;
        NSString *title = mode == YYIImportModeMerge ? @"合并导入" : @"覆盖导入";
        NSString *detail = mode == YYIImportModeMerge
            ? @"保留本机数据，只补充备份中的条目"
            : @"清空本机所选模块的原有数据后写入备份";
        [cell configureWithTitle:title
                          detail:detail
                   accessoryType:selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone];
    } else {
        NSString *detail = self.backupFileName ?: @"备份文件.zip";
        if (self.session.versionName.length > 0) {
            detail = [NSString stringWithFormat:@"%@ · %@ %@", detail, self.session.packageName ?: @"", self.session.versionName];
        }
        [cell configureWithTitle:@"重新选择备份文件"
                          detail:detail
                   accessoryType:UITableViewCellAccessoryDisclosureIndicator];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) {
        NSNumber *number = self.session.availableModules[indexPath.row];
        if (![YYIUserDataBackupManager hasBackupFullAccess] &&
            [YYIUserDataBackupManager requiresFullAccessForModule:(YYIBackupModule)number.integerValue]) {
            [self showAlertWithTitle:@"暂不可用" message:[YYIUserDataBackupManager fullAccessRequiredReason]];
            return;
        }
        if ([self.selectedModules containsObject:number]) {
            [self.selectedModules removeObject:number];
        } else {
            [self.selectedModules addObject:number];
        }
        [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
    } else if (indexPath.section == 1) {
        self.importMode = indexPath.row == 0 ? YYIImportModeMerge : YYIImportModeOverwrite;
        [tableView reloadSections:[NSIndexSet indexSetWithIndex:1] withRowAnimation:UITableViewRowAnimationNone];
    } else {
        [self presentImportPicker];
    }
}

- (nullable UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    NSString *text = [self footerTextForSection:section];
    if (text.length == 0) {
        return nil;
    }
    UILabel *label = [[UILabel alloc] init];
    label.numberOfLines = 0;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor yyi_detailColor];
    label.text = text;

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
    NSString *text = [self footerTextForSection:section];
    if (text.length == 0) {
        return CGFLOAT_MIN;
    }
    CGRect rect = [text boundingRectWithSize:CGSizeMake(CGRectGetWidth(tableView.bounds) - 32, CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin
                                  attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:13]}
                                     context:nil];
    return ceil(CGRectGetHeight(rect)) + 16;
}

- (NSString *)footerTextForSection:(NSInteger)section {
    if (section == 0) {
        NSString *text = @"设置、剪贴板与键盘布局在导入后立即落盘；常用语与自造词在键盘下次弹出时加载。";
        if (![YYIUserDataBackupManager hasBackupFullAccess]) {
            text = [text stringByAppendingFormat:@"\n未开启完全访问：当前仅可导入设置模块；%@。",
                    [YYIUserDataBackupManager fullAccessRequiredReason]];
        }
        return text;
    }
    if (section == 1) {
        if (self.importMode == YYIImportModeOverwrite) {
            return @"覆盖：清空本机所选模块的原有数据后写入备份。";
        }
        return @"合并：保留本机数据，只补充备份中的条目；自造词按方案整套替换同名词库。";
    }
    return @"";
}

#pragma mark - 提示

- (void)showAlertWithTitle:(NSString *)title message:(nullable NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
