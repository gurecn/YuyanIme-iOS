//
//  YYIShortcutPhraseViewController.m
//  Keyboard
//
//

#import "YYIShortcutPhraseViewController.h"
#import "YYIShortcutPhraseCell.h"

#import "YYIPhraseStore.h"

#import "UIColor+YYIColor.h"
#import "UIColor+YYIColorStandard.h"
#import "YYIEmptyView.h"
#import "YYIPrivacyManager.h"
#import "YYILocalStorageManager.h"
#import "YYIKeyboardLocalStorage.h"
#import "YYIInputView.h"

static const CGFloat kPhraseEditorHeight = 108;
static const NSUInteger kMaxPhraseContentCount = 300;

typedef NS_ENUM(NSUInteger, YYIPhraseEditorField) {
    YYIPhraseEditorFieldContent,
    YYIPhraseEditorFieldCode,
};

@interface YYIShortcutPhraseViewController ()<UITableViewDataSource, UITableViewDelegate> {
    NSMutableArray <YYIPhrase *> *_dataArray;
    BOOL _isAdding;
    YYIPhraseEditorField _activeField;
    NSString *_draftContent;
    NSString *_draftCode;
    /// 内容框的插入点，按 UTF-16 偏移量记录在 _draftContent 里
    NSUInteger _contentCursor;
    /// 编辑时原内容，保存时内容变了要先删旧条目
    NSString *_originContent;
    /// 用户是否手动改过编码；为 NO 时内容变化自动预览默认编码
    BOOL _codeEditedByUser;
}
@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet UIButton *addButton;
@property (weak, nonatomic) IBOutlet UIButton *backButton;
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;
@property (weak, nonatomic) IBOutlet UIView *headerView;
@property (weak, nonatomic) IBOutlet UIView *headerSeparatorView;

@property (nonatomic, strong) YYIEmptyView *emptyView;

@property (nonatomic, strong) UIView *editorBar;
@property (nonatomic, strong) UILabel *editorTitleLabel;
@property (nonatomic, strong) UILabel *codeValueLabel;
@property (nonatomic, strong) UILabel *contentValueLabel;
@property (nonatomic, strong) UIView *codeFieldView;
@property (nonatomic, strong) UIView *contentFieldView;
@property (nonatomic, strong) UIScrollView *contentScrollView;
@property (nonatomic, strong) UIView *contentCaretView;

@end

@implementation YYIShortcutPhraseViewController


- (void)viewDidLoad {
    [super viewDidLoad];

    UIColor *backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    self.view.backgroundColor = backgroundColor;
    _headerView.backgroundColor = backgroundColor;
    _tableView.backgroundColor = [UIColor yyi_grayColor];
    _titleLabel.textColor = [UIColor yyi_textColor];
    _headerSeparatorView.backgroundColor = [UIColor yyi_dividingLineColor];
    UIImage *backImage = [[UIImage imageNamed:@"ic_menu_back"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [_backButton setImage:backImage forState:UIControlStateNormal];
    _backButton.tintColor = [UIColor yyi_textColor];
    [_tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYIShortcutPhraseCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"cell"];
    _tableView.rowHeight = UITableViewAutomaticDimension;
    UIImage *addImage = [[UIImage imageNamed:@"ic_menu_plus"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [_addButton setImage:addImage forState:UIControlStateNormal];
    _addButton.tintColor = [UIColor blue_1];

    [self reloadData];


}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.emptyView.frame = self.tableView.frame;
    [self layoutContentEditor];
}

- (CGFloat)topOffset {
    // 编辑时抬高面板：负值让键盘整体加高，按键区保持原高度不被压缩
    return _isAdding ? -kPhraseEditorHeight : kTopTipbarHeight;
}

#pragma mark - Actions
- (IBAction)shouldAdd {
    [self beginAdding];
}

- (IBAction)shouldBack:(id)sender {
    // 左上角返回统一回到输入键盘，不再退回设置面板
    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
}

- (void)reloadData {
    // 常用语归引擎：直接列一遍，引擎顺带补齐九键编码、首次写入默认常用语
    _dataArray = [[YYIPhraseStore allPhrases] mutableCopy];
    [self.tableView reloadData];

    if (_dataArray.count == 0) {
        [self.view addSubview:self.emptyView];
    } else {
        [self.emptyView removeFromSuperview];
    }

}

#pragma mark - 键盘内新增常用语

- (CGFloat)contentHeight {
    return _isAdding ? kPhraseEditorHeight : [super contentHeight];
}

- (BOOL)isLocalTextEditing {
    return _isAdding;
}

- (void)beginAdding {
    [self beginAddingPhrase:nil];
}

- (void)beginEditingPhrase:(YYIPhrase *)phrase {
    [self beginAddingPhrase:phrase];
}

- (void)beginAddingPhrase:(YYIPhrase *)phrase {
    if (![YYILocalStorageManager share].hasFullAccess) {
        [self showMessage:@"请在“语燕输入法-其他”中开启「允许完全访问」"];
        return;
    }
    if ([YYIPrivacyManager isIncognito]) {
        [self showMessage:@"无痕模式下已禁用常用语"];
        return;
    }
    _isAdding = YES;
    _activeField = YYIPhraseEditorFieldContent;
    _originContent = phrase.content;
    _draftContent = phrase.content ?: @"";
    _contentCursor = _draftContent.length;
    _draftCode = phrase ? [YYIPhraseStore displayCodeForCodes:phrase.codes] : @"";
    // 已有条目的编码视为用户所有，改内容不自动覆盖；新增条目随内容自动预览默认编码
    _codeEditedByUser = (phrase != nil);
    [self showEditorBar];
    self.editorTitleLabel.text = phrase ? @"编辑常用语" : @"添加常用语";
    [self requestRelayout];
    // 编辑条刚创建时内容滚动容器 bounds 还是 0，先完成布局再渲染，否则回填的常用语会落成零宽不可见
    [self.view layoutIfNeeded];
    [self renderEditorFields];
    [self switchKeyboardForActiveField];
}

- (void)endAdding {
    if (!_isAdding) {
        return;
    }
    _isAdding = NO;
    _originContent = nil;
    _contentCursor = 0;
    _codeEditedByUser = NO;
    self.editorBar.hidden = YES;
    [self requestRelayout];
}

- (void)insertLocalText:(NSString *)text {
    if (!_isAdding || text.length == 0) {
        return;
    }
    NSString *cleaned = [self cleanedText:text forField:_activeField];
    if (cleaned.length == 0) {
        return;
    }
    if (_activeField == YYIPhraseEditorFieldCode) {
        // 编码以拼写串为准，上屏（空格选词等）时提交串与拼写一致，直接覆盖
        _codeEditedByUser = YES;
        _draftCode = cleaned.length > 30 ? [cleaned substringToIndex:30] : cleaned;
    } else {
        [self insertIntoContent:cleaned];
        [self refreshDraftCodeIfNeeded];
    }
    [self renderEditorFields];
}

- (void)updateComposingText:(NSString *)text {
    if (!_isAdding || _activeField != YYIPhraseEditorFieldCode) {
        return;
    }
    NSString *code = [self cleanedText:text forField:YYIPhraseEditorFieldCode];
    _codeEditedByUser = YES;
    _draftCode = code.length > 30 ? [code substringToIndex:30] : code;
    [self renderEditorFields];
}

- (void)deleteLocalText {
    if (!_isAdding) {
        return;
    }
    if (_activeField == YYIPhraseEditorFieldCode) {
        _codeEditedByUser = YES;
        _draftCode = [self droppingLastCharacter:_draftCode];
    } else {
        [self deleteFromContent];
        [self refreshDraftCodeIfNeeded];
    }
    [self renderEditorFields];
}

- (void)submitLocalText {
    if (!_isAdding) {
        return;
    }
    [self saveDraft];
}

- (void)saveDraft {
    if (![YYILocalStorageManager share].hasFullAccess) {
        [self showMessage:@"请在“语燕输入法-其他”中开启「允许完全访问」"];
        return;
    }
    NSString *content = [_draftContent stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (content.length == 0) {
        [self showMessage:@"请输入常用语内容"];
        return;
    }
    NSString *code = [_draftCode stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (code.length == 0) {
        [self showMessage:@"请点编码框输入拼音编码"];
        return;
    }
    if ([YYIPrivacyManager isIncognito]) {
        [self showMessage:@"无痕模式下已禁用常用语"];
        return;
    }
    if (![YYIPhraseStore addContent:content codes:code]) {
        [self showMessage:@"保存失败"];
        return;
    }
    // 编辑时引擎按内容定位条目：内容改了就先写入新条目，再删掉旧的
    if (_originContent.length > 0 && ![content isEqualToString:_originContent]) {
        [YYIPhraseStore removeContent:_originContent];
    }
    [self endAdding];
    [self reloadData];
}

// 编码只留 a-z：引擎只对纯字母编码补出九键、双拼写法；内容去掉换行
- (NSString *)cleanedText:(NSString *)text forField:(YYIPhraseEditorField)field {
    if (field == YYIPhraseEditorFieldCode) {
        NSMutableString *letters = [NSMutableString string];
        NSString *lowered = [text lowercaseString];
        for (NSUInteger i = 0; i < lowered.length; i++) {
            unichar c = [lowered characterAtIndex:i];
            if (c >= 'a' && c <= 'z') {
                [letters appendFormat:@"%C", c];
            }
        }
        return letters;
    }
    return [[text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]] componentsJoinedByString:@""];
}

- (NSString *)droppingLastCharacter:(NSString *)value {
    if (value.length == 0) {
        return value;
    }
    __block NSRange last = NSMakeRange(NSNotFound, 0);
    [value enumerateSubstringsInRange:NSMakeRange(0, value.length)
                              options:NSStringEnumerationByComposedCharacterSequences
                           usingBlock:^(NSString *substring, NSRange substringRange, NSRange enclosingRange, BOOL *stop) {
        last = substringRange;
    }];
    return last.location == NSNotFound ? @"" : [value substringToIndex:last.location];
}

// 编码字段用英文键盘，内容字段切回用户常用的中文键盘
- (void)switchKeyboardForActiveField {
    YYIKeyboardOperation operation = YYIKeyboardOperationToFullEn;
    if (_activeField == YYIPhraseEditorFieldContent) {
        switch ([YYIKeyboardLocalStorage share].chineseKeyboardType) {
            case YYIDefaultKeyboardTypeFullZh:
                operation = YYIKeyboardOperationToFullZh;
                break;
            case YYIDefaultKeyboardTypeDoublePinyin:
                operation = YYIKeyboardOperationToDoublePinyin;
                break;
            case YYIDefaultKeyboardTypeLx17:
                operation = YYIKeyboardOperationToLx17;
                break;
            case YYIDefaultKeyboardTypeStroke:
                operation = YYIKeyboardOperationToStroke;
                break;
            default:
                operation = YYIKeyboardOperationToNineZh;
                break;
        }
    }
    [self.delegate operationView:self shouldDoAction:operation];
}

- (void)requestRelayout {
    if ([self.hostView isKindOfClass:[YYIInputView class]]) {
        [(YYIInputView *)self.hostView refreshOperationLayout];
    }
}

#pragma mark - 编辑器 UI

- (void)showEditorBar {
    if (!self.editorBar) {
        [self buildEditorBar];
    }
    self.editorBar.hidden = NO;
    [self.view bringSubviewToFront:self.editorBar];
}

- (void)buildEditorBar {
    UIView *bar = [[UIView alloc] init];
    bar.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];
    bar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:bar];
    self.editorBar = bar;

    UILabel *title = [[UILabel alloc] init];
    title.text = @"添加常用语";
    title.font = [UIFont boldSystemFontOfSize:15];
    title.textColor = [UIColor yyi_textColor];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [bar addSubview:title];
    self.editorTitleLabel = title;

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    [cancel setTitleColor:[UIColor yyi_colorWithLightHexString:@"#666666" darkHexString:@"#A7A7AD"] forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:15];
    cancel.translatesAutoresizingMaskIntoConstraints = NO;
    [cancel addTarget:self action:@selector(shouldCancelAdding) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:cancel];

    UIButton *save = [UIButton buttonWithType:UIButtonTypeSystem];
    [save setTitle:@"保存" forState:UIControlStateNormal];
    [save setTitleColor:[UIColor yyi_colorWithLightHexString:@"#2869FF" darkHexString:@"#4C8DFF"] forState:UIControlStateNormal];
    save.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    save.translatesAutoresizingMaskIntoConstraints = NO;
    [save addTarget:self action:@selector(shouldSaveAdding) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:save];

    self.codeFieldView = [self editorFieldWithPlaceholder:@"快捷码" field:YYIPhraseEditorFieldCode];
    [bar addSubview:self.codeFieldView];
    self.contentFieldView = [self editorFieldWithPlaceholder:@"常用语内容" field:YYIPhraseEditorFieldContent];
    [bar addSubview:self.contentFieldView];

    [NSLayoutConstraint activateConstraints:@[
        [bar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [bar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [bar.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [bar.heightAnchor constraintEqualToConstant:kPhraseEditorHeight],

        [title.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor constant:12],
        [title.topAnchor constraintEqualToAnchor:bar.topAnchor constant:12],

        [save.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor constant:-12],
        [save.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],
        [cancel.trailingAnchor constraintEqualToAnchor:save.leadingAnchor constant:-16],
        [cancel.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],

        [self.codeFieldView.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor constant:12],
        [self.codeFieldView.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:10],
        [self.codeFieldView.heightAnchor constraintEqualToConstant:40],
        [self.codeFieldView.widthAnchor constraintEqualToConstant:96],

        [self.contentFieldView.leadingAnchor constraintEqualToAnchor:self.codeFieldView.trailingAnchor constant:8],
        [self.contentFieldView.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor constant:-12],
        [self.contentFieldView.topAnchor constraintEqualToAnchor:self.codeFieldView.topAnchor],
        [self.contentFieldView.heightAnchor constraintEqualToAnchor:self.codeFieldView.heightAnchor],
    ]];
}

- (UIView *)editorFieldWithPlaceholder:(NSString *)placeholder field:(YYIPhraseEditorField)field {
    UIView *fieldView = [[UIView alloc] init];
    fieldView.translatesAutoresizingMaskIntoConstraints = NO;
    fieldView.layer.cornerRadius = 6;
    fieldView.layer.borderWidth = 1;
    fieldView.layer.borderColor = [UIColor yyi_colorWithLightHexString:@"#DDDDDD" darkHexString:@"#3A3A3C"].CGColor;
    fieldView.tag = field;
    [fieldView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTapEditorField:)]];

    UILabel *label = [[UILabel alloc] init];
    label.font = [UIFont systemFontOfSize:14];
    label.textColor = [UIColor yyi_textColor];

    if (field == YYIPhraseEditorFieldCode) {
        label.lineBreakMode = NSLineBreakByTruncatingHead;
        label.translatesAutoresizingMaskIntoConstraints = NO;
        [fieldView addSubview:label];
        [NSLayoutConstraint activateConstraints:@[
            [label.leadingAnchor constraintEqualToAnchor:fieldView.leadingAnchor constant:8],
            [label.trailingAnchor constraintEqualToAnchor:fieldView.trailingAnchor constant:-8],
            [label.centerYAnchor constraintEqualToAnchor:fieldView.centerYAnchor],
        ]];
        self.codeValueLabel = label;
        return fieldView;
    }

    // 内容框做成单行可横向滚动：文本随光标定位，超出宽度时滚到光标处
    label.lineBreakMode = NSLineBreakByClipping;
    label.numberOfLines = 1;
    label.translatesAutoresizingMaskIntoConstraints = YES;
    self.contentValueLabel = label;

    UIView *caret = [[UIView alloc] init];
    caret.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#2869FF" darkHexString:@"#4C8DFF"];
    caret.hidden = YES;
    self.contentCaretView = caret;

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.clipsToBounds = YES;
    // 滚动由光标驱动，触摸交给外层 fieldView 的点击手势来定位光标
    scroll.userInteractionEnabled = NO;
    [scroll addSubview:label];
    [scroll addSubview:caret];
    [fieldView addSubview:scroll];
    self.contentScrollView = scroll;

    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:fieldView.leadingAnchor constant:8],
        [scroll.trailingAnchor constraintEqualToAnchor:fieldView.trailingAnchor constant:-8],
        [scroll.topAnchor constraintEqualToAnchor:fieldView.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:fieldView.bottomAnchor],
    ]];
    return fieldView;
}

- (void)onTapEditorField:(UITapGestureRecognizer *)tap {
    if (!_isAdding) {
        return;
    }
    YYIPhraseEditorField field = (YYIPhraseEditorField)tap.view.tag;
    _activeField = field;
    if (field == YYIPhraseEditorFieldContent) {
        [self moveContentCursorToTap:tap];
    }
    [self renderEditorFields];
    [self switchKeyboardForActiveField];
}

- (void)renderEditorFields {
    [self renderFieldView:self.codeFieldView label:self.codeValueLabel value:_draftCode placeholder:@"快捷码" active:_activeField == YYIPhraseEditorFieldCode];
    [self renderContentField];
}

// 用户没手动改过编码时，内容变化后用引擎派生的默认码做预览
- (void)refreshDraftCodeIfNeeded {
    if (_codeEditedByUser) {
        return;
    }
    _draftCode = [YYIPhraseStore defaultCodeForContent:_draftContent];
}

- (void)renderContentField {
    BOOL active = (_activeField == YYIPhraseEditorFieldContent);
    BOOL showPlaceholder = (_draftContent.length == 0);
    UILabel *label = self.contentValueLabel;
    if (showPlaceholder) {
        label.text = @"常用语内容";
        label.textColor = [UIColor yyi_colorWithLightHexString:@"#999999" darkHexString:@"#8E8E93"];
    } else {
        label.text = _draftContent;
        label.textColor = [UIColor yyi_textColor];
    }
    self.contentCaretView.hidden = (!active || showPlaceholder);
    self.contentFieldView.layer.borderColor = (active ? [UIColor yyi_colorWithLightHexString:@"#2869FF" darkHexString:@"#4C8DFF"] : [UIColor yyi_colorWithLightHexString:@"#DDDDDD" darkHexString:@"#3A3A3C"]).CGColor;
    [self layoutContentEditor];
}

// 按字号算文本宽度来摆放文本与光标，并把光标滚进可视区
- (void)layoutContentEditor {
    UIScrollView *scroll = self.contentScrollView;
    if (!scroll) {
        return;
    }
    CGFloat viewW = CGRectGetWidth(scroll.bounds);
    CGFloat viewH = CGRectGetHeight(scroll.bounds);
    if (viewW <= 0 || viewH <= 0) {
        return;
    }
    UIFont *font = self.contentValueLabel.font;
    NSDictionary *attrs = @{ NSFontAttributeName : font };
    CGFloat lineH = ceil(font.lineHeight);
    CGFloat textW = ceil([self.contentValueLabel.text sizeWithAttributes:attrs].width);
    self.contentValueLabel.frame = CGRectMake(0, (viewH - lineH) / 2.0, textW, lineH);

    CGFloat caretX = 0;
    BOOL showCaret = !self.contentCaretView.hidden;
    if (showCaret) {
        NSUInteger cursor = MIN(_contentCursor, _draftContent.length);
        NSString *prefix = [_draftContent substringToIndex:cursor];
        caretX = ceil([prefix sizeWithAttributes:attrs].width);
        self.contentCaretView.frame = CGRectMake(caretX, (viewH - lineH) / 2.0, 2, lineH);
    }

    CGFloat contentW = MAX(textW + 4, viewW);
    scroll.contentSize = CGSizeMake(contentW, viewH);

    if (showCaret) {
        CGFloat offsetX = scroll.contentOffset.x;
        CGFloat margin = 12;
        if (caretX + 2 > offsetX + viewW) {
            offsetX = caretX + 2 - viewW + margin;
        } else if (caretX < offsetX) {
            offsetX = caretX - margin;
        }
        CGFloat maxOffset = MAX(contentW - viewW, 0);
        offsetX = MIN(MAX(offsetX, 0), maxOffset);
        scroll.contentOffset = CGPointMake(offsetX, 0);
    }
}

- (void)moveContentCursorToTap:(UITapGestureRecognizer *)tap {
    if (_draftContent.length == 0) {
        _contentCursor = 0;
        return;
    }
    CGPoint point = [tap locationInView:self.contentValueLabel];
    _contentCursor = [self cursorIndexForContentX:point.x];
}

// 把点击横坐标吸附到最近的字符边界（按合成字符计算，避免拆开 emoji）
- (NSUInteger)cursorIndexForContentX:(CGFloat)x {
    NSString *text = _draftContent;
    if (text.length == 0) {
        return 0;
    }
    NSDictionary *attrs = @{ NSFontAttributeName : self.contentValueLabel.font };
    NSMutableArray<NSNumber *> *boundaries = [NSMutableArray arrayWithObject:@0];
    [text enumerateSubstringsInRange:NSMakeRange(0, text.length)
                             options:NSStringEnumerationByComposedCharacterSequences
                          usingBlock:^(NSString *substring, NSRange substringRange, NSRange enclosingRange, BOOL *stop) {
        [boundaries addObject:@(NSMaxRange(substringRange))];
    }];
    NSUInteger bestIndex = 0;
    CGFloat bestDistance = fabs(x);
    for (NSNumber *boundary in boundaries) {
        NSUInteger index = boundary.unsignedIntegerValue;
        CGFloat width = ceil([[text substringToIndex:index] sizeWithAttributes:attrs].width);
        CGFloat distance = fabs(width - x);
        if (distance < bestDistance) {
            bestDistance = distance;
            bestIndex = index;
        }
    }
    return bestIndex;
}

- (void)insertIntoContent:(NSString *)text {
    NSMutableString *draft = [NSMutableString stringWithString:_draftContent ?: @""];
    NSUInteger index = MIN(_contentCursor, draft.length);
    [draft insertString:text atIndex:index];
    if (draft.length > kMaxPhraseContentCount) {
        [draft deleteCharactersInRange:NSMakeRange(kMaxPhraseContentCount, draft.length - kMaxPhraseContentCount)];
    }
    _draftContent = [draft copy];
    _contentCursor = MIN(index + text.length, _draftContent.length);
}

- (void)deleteFromContent {
    if (_draftContent.length == 0 || _contentCursor == 0) {
        return;
    }
    NSUInteger index = MIN(_contentCursor, _draftContent.length);
    NSRange range = [_draftContent rangeOfComposedCharacterSequenceAtIndex:index - 1];
    _draftContent = [_draftContent stringByReplacingCharactersInRange:range withString:@""];
    _contentCursor = range.location;
}

- (void)renderFieldView:(UIView *)fieldView label:(UILabel *)label value:(NSString *)value placeholder:(NSString *)placeholder active:(BOOL)active {
    if (value.length > 0) {
        label.text = value;
        label.textColor = [UIColor yyi_textColor];
    } else {
        label.text = placeholder;
        label.textColor = [UIColor yyi_colorWithLightHexString:@"#999999" darkHexString:@"#8E8E93"];
    }
    fieldView.layer.borderColor = (active ? [UIColor yyi_colorWithLightHexString:@"#2869FF" darkHexString:@"#4C8DFF"] : [UIColor yyi_colorWithLightHexString:@"#DDDDDD" darkHexString:@"#3A3A3C"]).CGColor;
}

- (void)shouldCancelAdding {
    [self endAdding];
}

- (void)shouldSaveAdding {
    [self saveDraft];
}

// 居中浮层提示，短暂显示后自动消失
- (void)showMessage:(NSString *)message {
    static NSInteger kTipTag = 0x594C5450;
    [[self.view viewWithTag:kTipTag] removeFromSuperview];

    UIView *tip = [[UIView alloc] init];
    tip.tag = kTipTag;
    tip.backgroundColor = [UIColor colorWithWhite:0 alpha:0.8];
    tip.layer.cornerRadius = 6;
    tip.userInteractionEnabled = NO;
    tip.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:tip];

    UILabel *label = [[UILabel alloc] init];
    label.text = message;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor whiteColor];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [tip addSubview:label];

    [NSLayoutConstraint activateConstraints:@[
        [tip.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [tip.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [label.topAnchor constraintEqualToAnchor:tip.topAnchor constant:8],
        [label.bottomAnchor constraintEqualToAnchor:tip.bottomAnchor constant:-8],
        [label.leadingAnchor constraintEqualToAnchor:tip.leadingAnchor constant:12],
        [label.trailingAnchor constraintEqualToAnchor:tip.trailingAnchor constant:-12],
    ]];

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[weakSelf.view viewWithTag:kTipTag] removeFromSuperview];
    });
}

#pragma mark - delegate
#pragma mark ---UITableView
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYIShortcutPhraseCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell" forIndexPath:indexPath];
    YYIPhrase *phrase = _dataArray[indexPath.row];
    cell.contentLabel.attributedText = [self rowTextForPhrase:phrase];

    return cell;
}

// 编码提示用户用什么输入能带出这条常用语，取引擎补出的拼音那一条
- (NSAttributedString *)rowTextForPhrase:(YYIPhrase *)phrase {
    NSString *code = [YYIPhraseStore displayCodeForCodes:phrase.codes];
    NSMutableAttributedString *text = [[NSMutableAttributedString alloc] initWithString:phrase.content
                                                                             attributes:@{ NSForegroundColorAttributeName : [UIColor yyi_textColor],
                                                                                           NSFontAttributeName : [UIFont systemFontOfSize:15] }];
    if (code.length > 0) {
        [text appendAttributedString:[[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"  %@", code]
                                                                     attributes:@{ NSForegroundColorAttributeName : [UIColor yyi_colorWithLightHexString:@"#999999" darkHexString:@"#8E8E93"],
                                                                                   NSFontAttributeName : [UIFont systemFontOfSize:12] }]];
    }
    return text;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _dataArray.count;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    // 编辑面板打开时，不把候选内容上屏
    if (_isAdding) {
        return;
    }
    YYIPhrase *phrase = _dataArray[indexPath.row];
    [self.delegate operationView:self confirmText:phrase.content];
    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
}

#pragma mark - 左划编辑删除

// 与 Android 一致：左滑单条露出「编辑 / 删除」
- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (_isAdding || indexPath.row >= (NSInteger)_dataArray.count || ![YYILocalStorageManager share].hasFullAccess) {
        return nil;
    }
    YYIPhrase *phrase = _dataArray[indexPath.row];

    __weak typeof(self) weakSelf = self;
    UIContextualAction *deleteAction = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"删除" handler:^(UIContextualAction *action, UIView *sourceView, void (^completionHandler)(BOOL)) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        [YYIPhraseStore removeContent:phrase.content];
        [strongSelf reloadData];
        completionHandler(YES);
    }];

    UIContextualAction *editAction = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"编辑" handler:^(UIContextualAction *action, UIView *sourceView, void (^completionHandler)(BOOL)) {
        completionHandler(YES);
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf beginEditingPhrase:phrase];
        });
    }];
    editAction.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#2869FF" darkHexString:@"#4C8DFF"];

    UISwipeActionsConfiguration *configuration = [UISwipeActionsConfiguration configurationWithActions:@[deleteAction, editAction]];
    // 关掉整条滑出直接删除，避免误触
    configuration.performsFirstActionWithFullSwipe = NO;
    return configuration;
}

#pragma mark - setter && getter
- (YYIEmptyView *)emptyView {
    if (!_emptyView) {
        _emptyView = [YYIEmptyView emptyViewWithImage:[UIImage imageNamed:@"yyi_empty_shortcut"] message:@"暂无常用语"];
        _emptyView.topOffset = 0;
    }
    return _emptyView;
}

@end
