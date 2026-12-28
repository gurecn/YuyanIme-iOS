//
//  KeyboardViewController.m
//  Keyboard
//
//

#import "YYIKeyboardViewController.h"
#import "YYIKeyButton.h"
#import "YYIInputView.h"
#import "YYIKeyboardView.h"
#import "YYIOperationViewController.h"
#import "YYIPasteboardMonitor.h"
#import "UIResponder+OpenURL.h"
#import "YYIKeyboardLocalStorage.h"
#import "YYILocalStorageManager.h"
#import <YYIRime.h>
#import "YYIGroupFileManager.h"
#import "YYIPhraseStore.h"
#import "YYIInputView+Keyboard.h"
#import "YYIKeyboardSettingViewController.h"
#import "YYIKeyboardFeedbackManager.h"
#import "YYINumKeyboardView.h"
#import "UIScrollView+YYIScrollEdgeEffect.h"
#import "YYIPrivacyManager.h"
#import "YYIUserDataMigration.h"
#import "YYIPasteboardAllowGuideView.h"

@interface YYIKeyboardViewController ()<YYIPasteboardMonitorDelegate> {
    YYIInputView *_inputContentView;
    NSMutableArray *_keyboardRecoderArray;
    NSString *_documentIdentifier;
    NSString *_layoutSettingSignature;
    
}
@end
static BOOL kNeedsInputModeSwitchKey;
@implementation YYIKeyboardViewController
- (void)dealloc {
    YYILOG(@"键盘controller dealloc ==%@", self);
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // 首次构建键面前先定下切换键状态，避免首次布局时因状态变化再整套重建键面
    kNeedsInputModeSwitchKey = self.needsInputModeSwitchKey;
    [self setupData];
    [self setupUIs];
}

- (void)setupData {
    _keyboardRecoderArray = [NSMutableArray array];
    [YYIGroupFileManager markKeyboardAlive];
    [YYIGroupFileManager markKeyboardFullAccess:self.hasFullAccess];
    [YYIKeyboardFeedbackManager share].enable = self.hasFullAccess;
    [YYILocalStorageManager share].hasFullAccess = self.hasFullAccess;
    if (self.hasFullAccess) {
        // 剪贴板数据库改为按读写现开现关（见 YYILocalStorageManager openDatabase），这里不再预先建库
        [[YYIPasteboardMonitor share] start];
        [[YYIPasteboardMonitor share] addDelegate:self];
    }
    [[YYILocalStorageManager share] reloadUserDefaults];
    [[YYIKeyboardLocalStorage share] reloadFromDefaults];
    [self setupRimeWithPrivacy];
}

- (void)setupRimeWithPrivacy {
    BOOL hasPending = [YYIPrivacyManager hasPendingCleanup];
    YYIPrivacyMode mode = [YYIPrivacyManager mode];
    if (hasPending) {
        [YYIRime cleanupRime];
    } else {
        // 引擎按需建会话；启动引擎前确保旧会话已释放 LevelDB 锁
        [YYIRime flushUserData];
    }
    // 旧版用户数据还在扩展沙盒：先一次性上收到共享目录，再按路径交给引擎
    [YYIUserDataMigration migrateIfNeededWithFullAccess:self.hasFullAccess];
    NSString *userDataPath = [YYIGroupFileManager imeUserDataPathWithFullAccess:self.hasFullAccess].path;
    if (hasPending) {
        [YYIPrivacyManager removeUserDictionaryFiles];
    }
    [YYIRime setupRimeWithShareDataPath:nil userDataPath:userDataPath];
    if (hasPending) {
        if (mode == YYIPrivacyModeIncognito) {
            [YYIPhraseStore clearAll];
            [YYIUserDataMigration removeLegacyPhrasesFile];
        }
        [YYIPrivacyManager markCleanupApplied:[YYIPrivacyManager pendingCleanupToken]];
    }
    // 未授权时按隐私档下发：引擎停止学习用户词，*.userdb 不再增长
    [YYIRime setPrivacyMode:(mode != YYIPrivacyModeNormal) || !self.hasFullAccess];
}

- (void)setupUIs {
    [self reloadKeyboard];
    self.view.backgroundColor = [UIColor clearColor];
}
    
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    YYILOG(@"键盘controller viewWillDisappear ==%@", self);
    [_inputContentView exitKeyboardAdjustMode];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    // 键盘不在屏时停表；本进程还有别的键盘在屏时不能替它关
    if (![[YYIPasteboardMonitor share] hasVisibleKeyboardExcluding:self]) {
        [[YYIPasteboardMonitor share] stop];
        // 销毁会话释放词库与用户词 leveldb 的文件锁，否则扩展挂起时会被系统按 0xdead10cc 结束，
        // 下次弹出又变冷进程
        [YYIRime flushUserData];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_inputContentView collapseOneHandedControls];
    [YYIGroupFileManager markKeyboardFullAccess:self.hasFullAccess];
    [YYILocalStorageManager share].hasFullAccess = self.hasFullAccess;
    // 与 viewDidDisappear: 的停表配对；无「允许完全访问」时本来就不轮询
    if (self.hasFullAccess) {
        [[YYIPasteboardMonitor share] start];
        [[YYIPasteboardMonitor share] addDelegate:self];
    } else {
        [[YYIPasteboardMonitor share] stop];
    }
    [[YYILocalStorageManager share] reloadUserDefaults];
    [[YYIKeyboardLocalStorage share] reloadFromDefaults];
    if ([YYIPrivacyManager hasPendingCleanup]) {
        [self setupRimeWithPrivacy];
        [self reloadKeyboard];
        return;
    }
    // 授权状态或隐私档可能刚变化，先下发再决定是否重建键面
    [YYIRime setPrivacyMode:[YYIPrivacyManager isPrivacyEnabled] || !self.hasFullAccess];
    // 键盘外修改了双拼方案/按键提示后，重新进入键盘时按需重建，避免沿用旧提示
    NSString *signature = [self layoutSettingSignature];
    if (_layoutSettingSignature.length > 0 && ![signature isEqualToString:_layoutSettingSignature]) {
        [self reloadKeyboard];
    }
}

- (NSString *)layoutSettingSignature {
    YYIKBSettingModel *setting = [[YYILocalStorageManager share] inputSetting];
    return [NSString stringWithFormat:@"%@-%d-%ld-%d-%ld-%d-%d-%d",
            setting.doublePinyinSchema ?: @"",
            setting.doublePinyinMnemonic,
            (long)[YYIKeyboardLocalStorage share].keyboardType,
            setting.keyboardBalloonShow,
            (long)setting.longPressTimeout,
            setting.lx17WithLeftPrefix,
            setting.searchEnglishCell,
            setting.abcSpaceAuto];
}

static NSString *documentIdentifier = nil;
- (void)textDidChange:(id<UITextInput>)textInput {
    [self reloadAssociateWord];
    if (!_documentIdentifier || [_documentIdentifier isEqualToString:self.textDocumentProxy.documentIdentifier.UUIDString]) {
        return;
    }
    _documentIdentifier = self.textDocumentProxy.documentIdentifier.UUIDString;
    _inputContentView.keyboardView.returnKeyType = self.textDocumentProxy.returnKeyType;
    switch (self.textDocumentProxy.keyboardType) {
        case UIKeyboardTypeNumberPad:
        case UIKeyboardTypePhonePad:
        case UIKeyboardTypeDecimalPad:
        case UIKeyboardTypeNumbersAndPunctuation:
        case UIKeyboardTypeASCIICapableNumberPad:
            [self handleInput:nil action:YYIKeyActionToNum];
            break;
        case UIKeyboardTypeEmailAddress:
        case UIKeyboardTypeURL:
            [self handleInput:nil action:YYIKeyActionToEn];
            break;
        default:
            switch ([YYIKeyboardLocalStorage share].keyboardType) {
                case YYIDefaultKeyboardTypeNineZh:
                    [self handleInput:nil action:YYIKeyActionToNineZh];
                    break;
                case YYIDefaultKeyboardTypeFullZh:
                    [self handleInput:nil action:YYIKeyActionToZh];
                    break;
                case YYIDefaultKeyboardTypeFullEn:
                    [self handleInput:nil action:YYIKeyActionToEn];
                    break;
                case YYIDefaultKeyboardTypeDoublePinyin:
                    [self handleInput:nil action:YYIKeyActionToDoublePinyin];
                    break;
                case YYIDefaultKeyboardTypeLx17:
                    [self handleInput:nil action:YYIKeyActionToLx17];
                    break;
                case YYIDefaultKeyboardTypeStroke:
                    [self handleInput:nil action:YYIKeyActionToStroke];
                    break;
                default:
                    break;
            }
            break;
    }

}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self closeGestureDelay];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.view yyi_disableScrollEdgeEffectsRecursively];
    [self closeGestureDelay];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    _inputContentView.keyboardView.returnKeyType = self.textDocumentProxy.returnKeyType;

    kNeedsInputModeSwitchKey = self.needsInputModeSwitchKey;
    _inputContentView.needsInputModeSwitchKey = kNeedsInputModeSwitchKey;
    [_inputContentView.keyboardView.nextButton addTarget:self action:@selector(handleInputModeListFromView:withEvent:) forControlEvents:UIControlEventAllTouchEvents];
}

- (void)closeGestureDelay {
    for (UIGestureRecognizer *gesture in self.view.window.gestureRecognizers) {
        gesture.delaysTouchesBegan = NO;
        gesture.delaysTouchesEnded = NO;
    }
}

- (void)freeSubviews {
    [_inputContentView removeFromSuperview];
    _inputContentView = nil;
}

#pragma mark - request && response
- (void)queryUserdetail {
}

#pragma mark - Actions

- (void)reloadAssociateWord {
    NSString *keyword = self.textDocumentProxy.documentContextBeforeInput;
    [_inputContentView reloadAssociateWord:keyword];
}

- (void)handleLogout:(NSNotification *)notification {

    [self reloadKeyboard];
}

- (void)reloadKeyboard {
    [_inputContentView exitKeyboardAdjustMode];
    // 先移除旧输入视图，避免切换设置重建键盘后新旧键盘叠加
    [_inputContentView removeFromSuperview];
    _inputContentView = [[YYIInputView alloc] init];
    _inputContentView.inputVC = self;

    switch ([YYIKeyboardLocalStorage share].keyboardType) {
        case YYIDefaultKeyboardTypeNineZh:
            [self handleInput:nil action:YYIKeyActionToNineZh];
            break;
        case YYIDefaultKeyboardTypeFullZh:
            [self handleInput:nil action:YYIKeyActionToZh];
            break;
        case YYIDefaultKeyboardTypeFullEn:
            [self handleInput:nil action:YYIKeyActionToEn];
            break;
        case YYIDefaultKeyboardTypeDoublePinyin:
            [self handleInput:nil action:YYIKeyActionToDoublePinyin];
            break;
        case YYIDefaultKeyboardTypeLx17:
            [self handleInput:nil action:YYIKeyActionToLx17];
            break;
        case YYIDefaultKeyboardTypeStroke:
            [self handleInput:nil action:YYIKeyActionToStroke];
            break;
        default:
            break;
    }

    __weak typeof(self)weakSelf = self;
    _inputContentView.keyButtonClick = ^(NSString *text, YYIKeyAction action) {
        [weakSelf handleInput:text action:action];
    };
    _inputContentView.shouldDoAction = ^(YYIKeyboardOperation action) {
        [weakSelf handleKeyboardOperation:action];
    };
    _layoutSettingSignature = [self layoutSettingSignature];
}

- (BOOL)isNumberKeyboardActive {
    return [_inputContentView.keyboardView isKindOfClass:[YYINumKeyboardView class]];
}

// 数字键盘的按键直接写入输入框，宿主应用把这次插入真正应用后 documentContextBeforeInput 才会更新；
// 因此延后一个 runloop 再读光标前文本，才能扫到包含最新按键的完整算式
- (void)reloadExpressionCandidatesAfterCommit {
    if (![self isNumberKeyboardActive]) {
        return;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [weakSelf reloadAssociateWord];
    });
}

- (void)handleInput:(NSString *)text action:(YYIKeyAction)action {

    // 面板内自托管输入（如键盘内新增常用语）：上屏与退格改投到面板，不写进宿主输入框
    YYIOperationViewController *localEditor = _inputContentView.operationViewController;
    if (localEditor.isLocalTextEditing) {
        switch (action) {
            case YYIKeyActionCharacter:
                if (text.length == 0) {
                    return;
                }
                if ([text isEqualToString:@"\r"] || [text isEqualToString:@"\n"]) {
                    [localEditor submitLocalText];
                } else {
                    [localEditor insertLocalText:text];
                }
                return;
            case YYIKeyActionDelete:
                [localEditor deleteLocalText];
                return;
            case YYIKeyActionSend:
                [localEditor submitLocalText];
                return;
            default:
                break;
        }
    }

/// 按键处理
    switch (action) {
        case YYIKeyActionCharacter:
        {
            if (text) {
                [self.textDocumentProxy insertText:text];
            }
            [self reloadExpressionCandidatesAfterCommit];
            break;
        }

        case YYIKeyActionDelete: {
            [self deleteBackward];
            [self reloadAssociateWord];
            [self reloadExpressionCandidatesAfterCommit];
            break;
        }
        case YYIKeyActionSend: {

            [self.textDocumentProxy insertText:@"\n"];
            break;
        }

        case YYIKeyActionBack: {
            [self backToLastKeyboard];
            break;
        }

        default:
            break;
    }

    if ([self handleKeyboardChange:action]) {
        [_keyboardRecoderArray addObject:@(action)];
    }
}

- (BOOL)handleKeyboardChange:(YYIKeyAction)action {
    YYIKeyboardView *keyboard;

    switch (action) {
        case YYIKeyActionToZh: { // 中文全键盘
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeZh needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            // 未授权时 YYIKeyboardLocalStorage 自动回落扩展本地 defaults，不再静默丢弃
            [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeFullZh;
            [YYIKeyboardLocalStorage share].chineseKeyboardType = YYIDefaultKeyboardTypeFullZh;
            break;
        }

        case YYIKeyActionToNineZh: { // 中文九键盘
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeNineZh needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeNineZh;
            [YYIKeyboardLocalStorage share].chineseKeyboardType = YYIDefaultKeyboardTypeNineZh;
            break;
        }
        case YYIKeyActionToDoublePinyin: { // 双拼全键盘
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeDoublePinyin needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeDoublePinyin;
            [YYIKeyboardLocalStorage share].chineseKeyboardType = YYIDefaultKeyboardTypeDoublePinyin;
            break;
        }
        case YYIKeyActionToLx17: { // 乱序17
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeLx17 needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeLx17;
            [YYIKeyboardLocalStorage share].chineseKeyboardType = YYIDefaultKeyboardTypeLx17;
            break;
        }
        case YYIKeyActionToStroke: { // 笔画
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeStroke needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeStroke;
            [YYIKeyboardLocalStorage share].chineseKeyboardType = YYIDefaultKeyboardTypeStroke;
            break;
        }
        case YYIKeyActionToEn: { // 英文全键盘
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeEn needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeFullEn;
            break;
        }
        case YYIKeyActionToNum: {// 数字键盘
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeNum needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            break;
        }

        case YYIKeyActionToSymbol: { // 符号键盘
            keyboard = [YYIKeyboardView keyboardView:YYIKeyboardTypeSymbol needsInputModeSwitchKey:kNeedsInputModeSwitchKey];
            break;
        }
        default:
            break;
    }
    if (!keyboard) {
        return NO;
    }
    [_inputContentView setupKeyboard:keyboard];
    keyboard.returnKeyType = self.textDocumentProxy.returnKeyType;
    [_inputContentView.keyboardView.nextButton addTarget:self action:@selector(handleInputModeListFromView:withEvent:) forControlEvents:UIControlEventAllTouchEvents];
    _layoutSettingSignature = [self layoutSettingSignature];
    return YES;
}

- (void)backToLastKeyboard {
    [_keyboardRecoderArray removeLastObject];
    YYIKeyAction action = [[_keyboardRecoderArray lastObject] intValue];
    [self handleKeyboardChange:action];
}

- (void)deleteBackward {
    [self.textDocumentProxy deleteBackward];
}

- (void)handleKeyboardOperation:(YYIKeyboardOperation)action {
    switch (action) {
        case YYIKeyboardOperationBackDelete: {
            [self deleteBackward];
            break;
        }
        case YYIKeyboardOperationClipboard:
        case YYIKeyboardOperationShortcutPhrase: {
            if (!self.hasFullAccess) {
                [_inputContentView yyi_showToast:@"请在“语燕输入法-其他”中开启「允许完全访问」"];
                break;
            }
            if (_inputContentView.operationViewController.operation == action) {
                [_inputContentView setupOperationViewControllerWithOperation:YYIKeyboardOperationRemove];
            } else {
                [_inputContentView setupOperationViewControllerWithOperation:action];
            }
            break;
        }
        case YYIKeyboardOperationShowMoreSetting: {
            if (!self.hasFullAccess) {
                [_inputContentView yyi_showToast:@"请在“语燕输入法-其他”中开启「允许完全访问」"];
                break;
            }
            [self openMoreSetting];
            break;
        }

        case YYIKeyboardOperationDismissKeyboard: {
            [self dismissKeyboard];
            break;
        }
        /// 切换键盘
        case YYIKeyboardOperationToFullEn: {
            [self handleInput:nil action:YYIKeyActionToEn];
            break;
        }
        case YYIKeyboardOperationToFullZh: {
            [self handleInput:nil action:YYIKeyActionToZh];
            break;
        }
        case YYIKeyboardOperationToNineZh: {
            [self handleInput:nil action:YYIKeyActionToNineZh];
            break;
        }
        case YYIKeyboardOperationToDoublePinyin: {
            [self handleInput:nil action:YYIKeyActionToDoublePinyin];
            break;
        }
        case YYIKeyboardOperationToLx17: {
            [self handleInput:nil action:YYIKeyActionToLx17];
            break;
        }
        case YYIKeyboardOperationToStroke: {
            [self handleInput:nil action:YYIKeyActionToStroke];
            break;
        }
        case YYIKeyboardOperationAdjustKeyboard: {
            [_inputContentView setupOperationViewControllerWithOperation:YYIKeyboardOperationRemove];
            [_inputContentView enterKeyboardAdjustMode];
            break;
        }
        case YYIKeyboardOperationOneHanded: {
            [_inputContentView setupOperationViewControllerWithOperation:YYIKeyboardOperationRemove];
            [_inputContentView setOneHandedEnabled:![YYIKeyboardLocalStorage share].isOneHandedEnabled];
            break;
        }
        case YYIKeyboardOperationCustom: {
            YYIKeyboardSettingViewController *settingVC = nil;
            if ([_inputContentView.operationViewController isKindOfClass:[YYIKeyboardSettingViewController class]]) {
                settingVC = (YYIKeyboardSettingViewController *)_inputContentView.operationViewController;
            } else {
                YYIOperationViewController *vc = [_inputContentView setupOperationViewControllerWithOperation:YYIKeyboardOperationSetting];
                if ([vc isKindOfClass:[YYIKeyboardSettingViewController class]]) {
                    settingVC = (YYIKeyboardSettingViewController *)vc;
                }
            }
            [settingVC enterMenuEditMode];
            break;
        }
        case YYIKeyboardOperationMenuEditDone: {
            [_inputContentView setToolBarMenuEditMode:NO];
            [_inputContentView setupOperationViewControllerWithOperation:YYIKeyboardOperationRemove];
            break;
        }
        default: {
            // TODO: 设计不合理
            if (_inputContentView.operationViewController.operation == action) {
                [_inputContentView setupOperationViewControllerWithOperation:YYIKeyboardOperationRemove];
            } else {
                [_inputContentView setupOperationViewControllerWithOperation:action];
            }
            break;
        }
    }
}

#pragma mark - delegate
#pragma mark ---YYIPasteboardMonitorDelegate
- (void)pasteboardMonitorDidReadPasteboard:(BOOL)prompted {
    if (!prompted) {
        [YYIPasteboardAllowGuideView handleSilentPasteboardReadInView:self.view];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [YYIPasteboardAllowGuideView handlePasteboardCopyInView:self.view settingsHandler:^{
        [weakSelf openPasteboardSetting];
    }];
}

- (void)pasteboardDidChanged:(NSString *)string {
    if (!self.hasFullAccess) {
        return;
    }
    if ([YYIPrivacyManager isIncognito]) {
        return;
    }
    if ([string isEqualToString:[YYIKeyboardLocalStorage share].lastPasteboardContent]) {
        return;
    }
    [YYIKeyboardLocalStorage share].lastPasteboardContent = string;
    [[YYILocalStorageManager share] savePasteboardContent:string];
}

#pragma mark - setter && getter
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey, id> *)change context:(void *)context {
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
}

@end




