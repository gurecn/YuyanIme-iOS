//
//  YYIInputView+Keyboard.m
//  Keyboard
//
//

#import "YYIInputView+Keyboard.h"
#import "YYIOperationViewController.h"
#import "YYILocalStorageManager.h"
#import "YYIKeyboardView.h"
#import "YYICandidateWordsView.h"
#import "YYIStatusBarView.h"
#import "YYIInputViewToolBar.h"
#import "UIColor+YYIColor.h"
#import <objc/runtime.h>

static const NSInteger kYYIUserDictConfirmTag = 0x59444231;
static const NSInteger kYYIUserDictToastTag = 0x59444232;
static char kYYIUserDictConfirmHandlerKey;

@implementation YYIInputView (Keyboard)
// 切换输入法键盘
- (void)setupKeyboard:(YYIKeyboardView *)keyboardView  {
    if (keyboardView == self.keyboardViewContainer.keyboardView) {
        return;
    }
    [self collapseOneHandedControls];
    YYIKBSettingModel *setting = [[YYILocalStorageManager share] inputSetting];

    keyboardView.showEmoji = setting.showEmoji;
    keyboardView.traditionalInput = setting.jianFanChange;
    keyboardView.extendedCharset = setting.extendedCharset;
    keyboardView.cnEnInput = setting.cnEnInput;
    keyboardView.datePredict = setting.datePredict;
    keyboardView.showAssociateWords = setting.chineseThink;
    keyboardView.spaceSelectedCandidateWords = setting.spaceThink;
    keyboardView.searchEnglishCell = setting.searchEnglishCell;
    keyboardView.spaceAuto = setting.abcSpaceAuto;
    keyboardView.spaceSwipeMoveCursor = setting.spaceSwipeMoveCursor;
    keyboardView.spaceSwipeCursorSpeed = setting.spaceSwipeMoveCursorSpeed > 0 ? setting.spaceSwipeMoveCursorSpeed : 10;
    keyboardView.keyboardBalloonShow = setting.keyboardBalloonShow;
    keyboardView.longPressTimeout = setting.longPressTimeout;
    keyboardView.lx17WithLeftPrefix = setting.lx17WithLeftPrefix;
    keyboardView.inputVC = self.inputVC;

    keyboardView.hostView = self;
    keyboardView.bubbleView = self.bubbleView;
    keyboardView.delegate = self;
    self.keyboardViewContainer.keyboardView = keyboardView;

    self.candidateWordsView.delegate = self;
    self.candidateWordsView.showPinyin = [keyboardView showsCandidatePinyin];
    self.candidateWordsView.words = nil;
    [self.statusBarView updatePreViewText:nil underLineRange:NSMakeRange(0, 0)];
}



#pragma mark ---YYIKeyboardViewDelegate

- (void)keyboardView:(YYIKeyboardView *)keyboardView confirmText:(NSString *)text {
    [self collapseOneHandedControls];
    // 数据上屏之后清理拼音区和候选区
    [YYILocalStorageManager share].entryCount ++;
    if (self.keyButtonClick) {
        self.keyButtonClick(text, YYIKeyActionCharacter);
    }
}

- (void)keyboardView:(YYIKeyboardView *)keyboardView confirmEnglishWord:(NSString *)word {
    [self collapseOneHandedControls];
    [YYILocalStorageManager share].entryCount ++;
    if (self.keyButtonClick) {
        NSString *documentContextBeforeInput = self.inputVC.textDocumentProxy.documentContextBeforeInput;
        if (documentContextBeforeInput) {
            NSError *error = nil;
            NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"[a-zA-Z0-9]+$" options:NSRegularExpressionCaseInsensitive error:&error];
            NSArray<NSTextCheckingResult *> *result = [regex matchesInString:documentContextBeforeInput options:0 range:NSMakeRange(0, documentContextBeforeInput.length)];

            if (result.count > 0) {
                word = [NSString stringWithFormat:@" %@", word];
            }
        }
       
        NSString *output = word;
        if (keyboardView.spaceAuto) {
            output = [output stringByAppendingString:@" "];
        }
        self.keyButtonClick(output, YYIKeyActionCharacter);
    }
}

- (void)keyboardView:(YYIKeyboardView *)keyboardView shouldDoAction:(YYIKeyAction)action {
    [self collapseOneHandedControls];
    if (self.keyButtonClick) {
        self.keyButtonClick(nil, action);
    }
}

- (void)keyboardView:(YYIKeyboardView *)keyboardView moveCursorBy:(NSInteger)offset {
    if (self.operationViewController.isLocalTextEditing) {
        return;
    }
    [self.inputVC.textDocumentProxy adjustTextPositionByCharacterOffset:offset];
}

- (void)keyboardView:(YYIKeyboardView *)keyboardView
      candidateWords:(NSArray<NSString *> *)candidateWords
              pinyin:(NSArray<NSString *> *)aPinyinWords
    confirmingPinyin:(NSString *)aConfirmingPinyin
      underLineRange:(NSRange)underLineRange {
    [self.statusBarView updatePreViewText:aConfirmingPinyin underLineRange:underLineRange];

    // 键盘内编辑（如新增常用语）时，编码字段实时显示当前拼写串
    if (self.operationViewController.isLocalTextEditing) {
        [self.operationViewController updateComposingText:aConfirmingPinyin];
    }

    self.candidateWordsView.isThink = aConfirmingPinyin.length == 0;
    self.candidateWordsView.words = candidateWords;
    self.candidateWordsView.pinyin = aPinyinWords;
}

#pragma mark ---YYICandidateWordsDelegate
- (void)candidateWordsView:(UIView *)candidateWordsView didChangeVisible:(BOOL)visible {
    if (candidateWordsView == self.candidateWordsView) {
        self.toolBar.hidden = visible;
    }
}

- (void)candidateWordsView:(YYICandidateWordsView *)candidateWordsView didSelectedAtIndex:(NSInteger)index {
    [self collapseOneHandedControls];
    [self.keyboardViewContainer.keyboardView selectCandidateAt:index];
}

- (void)candidateWordsView:(YYICandidateWordsView *)candidateWordsView shouldExpand:(BOOL)shouldExpand {
    self.candidateHeight.constant = shouldExpand ? [self currentKeyboardHeight] + kToolBarHeight : kToolBarHeight;
    [self layoutIfNeeded];
}

- (void)candidateWordsView:(YYICandidateWordsView *)candidateWordsView shouldDoAction:(YYICandidateWordsAction)action {
    switch (action) {
        case YYICandidateWordsActionReset: {
            [self.keyboardViewContainer.keyboardView reset];
            break;
        }

        case YYICandidateWordsActionDel: {
            [self.keyboardViewContainer.keyboardView backDelete];
            break;
        }
            
        default:
            break;
    }
}

- (void)candidateWordsView:(YYICandidateWordsView *)candidateWordsView didSelectedPinyinAtIndex:(NSInteger)index {
    [self collapseOneHandedControls];
    [self.keyboardViewContainer.keyboardView selectedPinyinAtIndex:index];
}

- (NSArray *)candidateWordsView:(UIView *)candidateWordsView loadMoreFromIndex:(NSInteger)index {
    return [self.keyboardViewContainer.keyboardView loadMoreCandidateWordsFromIndex:index];
}

#pragma mark ---候选词长按删除用户词
- (void)candidateWordsView:(UIView *)candidateWordsView didLongPressAtIndex:(NSInteger)index text:(NSString *)text {
    YYIKeyboardView *keyboardView = self.keyboardViewContainer.keyboardView;
    // 只有用户词典中自动学习的词可删除，系统词库的词一律拒绝
    if (![keyboardView isUserDictCandidateAtIndex:index]) return;
    __weak typeof(self) weakSelf = self;
    [self yyi_confirmDeleteWord:text handler:^{
        [weakSelf.keyboardViewContainer.keyboardView deleteUserDictCandidateAtIndex:index];
        [weakSelf yyi_showToast:@"已删除"];
    }];
}

- (void)yyi_confirmDeleteWord:(NSString *)word handler:(void (^)(void))handler {
    [self yyi_removeConfirmOverlay];

    UIView *overlay = [[UIView alloc] initWithFrame:self.bounds];
    overlay.tag = kYYIUserDictConfirmTag;
    overlay.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(yyi_cancelConfirm:)];
    tap.cancelsTouchesInView = NO;
    [overlay addGestureRecognizer:tap];
    objc_setAssociatedObject(overlay, &kYYIUserDictConfirmHandlerKey, [handler copy], OBJC_ASSOCIATION_COPY_NONATOMIC);

    UIView *card = [[UIView alloc] init];
    card.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#2C2C2E"];
    card.layer.cornerRadius = 12;
    card.layer.masksToBounds = YES;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [overlay addSubview:card];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"删除用户词";
    title.font = [UIFont boldSystemFontOfSize:16];
    title.textColor = [UIColor yyi_textColor];
    title.textAlignment = NSTextAlignmentCenter;
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:title];

    UILabel *message = [[UILabel alloc] init];
    message.text = [NSString stringWithFormat:@"确定删除“%@”吗？删除后该词将不再被自动联想。", word ?: @""];
    message.font = [UIFont systemFontOfSize:14];
    message.textColor = [UIColor yyi_colorWithLightHexString:@"#595959" darkHexString:@"#A7A7AD"];
    message.textAlignment = NSTextAlignmentCenter;
    message.numberOfLines = 0;
    message.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:message];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:15];
    [cancel setTitleColor:[UIColor yyi_colorWithLightHexString:@"#666666" darkHexString:@"#A7A7AD"] forState:UIControlStateNormal];
    cancel.translatesAutoresizingMaskIntoConstraints = NO;
    [cancel addTarget:self action:@selector(yyi_cancelConfirm:) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:cancel];

    UIButton *confirm = [UIButton buttonWithType:UIButtonTypeSystem];
    [confirm setTitle:@"删除" forState:UIControlStateNormal];
    confirm.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [confirm setTitleColor:[UIColor yyi_colorWithLightHexString:@"#D93333" darkHexString:@"#FF6961"] forState:UIControlStateNormal];
    confirm.translatesAutoresizingMaskIntoConstraints = NO;
    [confirm addTarget:self action:@selector(yyi_doConfirm:) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:confirm];

    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:overlay.centerYAnchor],
        [card.widthAnchor constraintEqualToConstant:280],

        [title.topAnchor constraintEqualToAnchor:card.topAnchor constant:20],
        [title.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],
        [title.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],

        [message.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:12],
        [message.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],
        [message.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],

        [cancel.topAnchor constraintEqualToAnchor:message.bottomAnchor constant:16],
        [cancel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [cancel.heightAnchor constraintEqualToConstant:44],
        [cancel.widthAnchor constraintEqualToAnchor:confirm.widthAnchor],
        [cancel.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],

        [confirm.topAnchor constraintEqualToAnchor:cancel.topAnchor],
        [confirm.leadingAnchor constraintEqualToAnchor:cancel.trailingAnchor],
        [confirm.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [confirm.heightAnchor constraintEqualToAnchor:cancel.heightAnchor],
    ]];

    [self addSubview:overlay];
}

- (void)yyi_cancelConfirm:(id)sender {
    // 只有点中遮罩空白处或“取消”才关闭，点卡片内部不处理
    if ([sender isKindOfClass:[UITapGestureRecognizer class]]) {
        UITapGestureRecognizer *tap = sender;
        UIView *overlay = tap.view;
        UIView *card = overlay.subviews.firstObject;
        CGPoint point = [tap locationInView:overlay];
        if (CGRectContainsPoint(card.frame, point)) {
            return;
        }
    }
    [self yyi_removeConfirmOverlay];
}

- (void)yyi_doConfirm:(UIButton *)sender {
    UIView *overlay = [self viewWithTag:kYYIUserDictConfirmTag];
    void (^handler)(void) = objc_getAssociatedObject(overlay, &kYYIUserDictConfirmHandlerKey);
    [self yyi_removeConfirmOverlay];
    if (handler) {
        handler();
    }
}

- (void)yyi_removeConfirmOverlay {
    [[self viewWithTag:kYYIUserDictConfirmTag] removeFromSuperview];
}

- (void)yyi_showToast:(NSString *)text {
    [[self viewWithTag:kYYIUserDictToastTag] removeFromSuperview];

    UIView *container = [[UIView alloc] init];
    container.tag = kYYIUserDictToastTag;
    container.backgroundColor = [UIColor colorWithWhite:0 alpha:0.8];
    container.layer.cornerRadius = 8;
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.userInteractionEnabled = NO;
    [self addSubview:container];

    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:14];
    label.textColor = [UIColor whiteColor];
    label.numberOfLines = 0;
    label.textAlignment = NSTextAlignmentCenter;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:label];

    [NSLayoutConstraint activateConstraints:@[
        [container.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [container.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:8],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-8],
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:14],
        [label.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-14],
    ]];

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[weakSelf viewWithTag:kYYIUserDictToastTag] removeFromSuperview];
    });
}
@end
