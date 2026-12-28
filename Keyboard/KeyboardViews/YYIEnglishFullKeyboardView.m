//
//  YYIEnglishFullKeyboardView.m
//  Keyboard
//
//

#import "YYIEnglishFullKeyboardView.h"
#import "YYISymbolManager.h"
#import "YYIKeyButton.h"
#import "UIColor+YYIColor.h"
#import "YYIFullKeyboardView.h"
#import "NSString+YYIHepler.h"
#import "YYIBubbleView.h"
#import <YYIRime.h>
#import <YYIRimeContext.h>
#import "YYIKeyboardLocalStorage.h"
#import "YYILocalStorageManager.h"

@interface YYIEnglishFullKeyboardView ()<YYIFullKeyboardViewDelegate, YYIRimeDelegate> {
    BOOL _needsInputModeSwitchKey; /// 全面屏的键盘，自带输入法切换按钮
    BOOL _isCapsLock;
    YYIKeyButton *_shiftButton;
    YYIKeyButton *_sendButton;

    BOOL _alwaysCapsLock;
    // 单击 Shift 的首字母大写对整个词生效：打后续字母时键面复位，但候选与上屏仍保持首字母大写，直到单词上屏
    BOOL _wordCapital;
    YYIRime *_engine;

    NSString *_previewText;
    NSArray *_candidateWords;
    NSArray <NSArray *> *_dataArray;
}
@property (nonatomic, strong) YYIFullKeyboardView *keyboardView;
@property (nonatomic, assign) BOOL isCapsLock;
@property (nonatomic, strong) UITapGestureRecognizer *doubleTap;
@end

@implementation YYIEnglishFullKeyboardView
- (instancetype)init {
    return [self init:NO];
}

- (instancetype)init:(BOOL)needsInputModeSwitchKey {
    self = [super init];
    if (self) {
        _needsInputModeSwitchKey = needsInputModeSwitchKey;
        [self initData];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self syncSpellModeIfNeeded];
    [self updateFrame];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setBubbleView:(YYIBubbleView *)bubbleView {
    [super setBubbleView:bubbleView];
    [self applyKeyConfiguration];
}

- (void)applyKeyConfiguration {
    for (UIView *view in _keyboardView.subviews) {
        if (![view isKindOfClass:[YYIKeyButton class]]) {
            continue;
        }
        YYIKeyButton *button = (YYIKeyButton *)view;
        button.delegate = self.bubbleView;
        button.showTapBubble = self.keyboardBalloonShow;
        button.longPressTimeout = self.longPressTimeout;
    }
}

- (void)selectCandidateAt:(NSInteger)index {
    [_engine selectCandidateAtIndex:index];
}

- (void)inputTextDidChange:(NSString *)keyword {
    [self updateAutoCapsLock:keyword];
}

- (void)reset {
    [_engine reset];
    [self finishWordCapital];
}

- (void)backDelete {
    [_engine backspace];
    // 退格把编码删空说明当前词已放弃，临时 Shift 复位
    if (_previewText.length == 0) {
        [self finishWordCapital];
    }
}

#pragma mark - Data
- (void)initData {
    _engine = [[YYIRime alloc] initWithSchema:YYIRimeSchemaEnglish];
    _engine.delegate = self;
    _isCapsLock = NO;
    _alwaysCapsLock = NO;
    _wordCapital = NO;
    [self updateEngineCharCase];

    [self setupUI];
    // App 里切换英文设置时，App Group defaults 变化会发通知，键盘在屏时立即同步模式与图标
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleDefaultsDidChange:)
                                                 name:NSUserDefaultsDidChangeNotification
                                               object:nil];
}

- (void)handleDefaultsDidChange:(NSNotification *)notification {
    if (![NSThread isMainThread]) {
        __weak typeof(self) wSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            [wSelf syncSpellModeIfNeeded];
        });
        return;
    }
    [self syncSpellModeIfNeeded];
}

/// 从存储实时同步英文拼写模式；设置页或长按 Shift 改了开关后，键盘属性保持最新
- (void)syncSpellModeIfNeeded {
    BOOL enabled = [[YYILocalStorageManager share] searchEnglishCellEnabled];
    if (enabled != self.searchEnglishCell) {
        self.searchEnglishCell = enabled;
    }
}

/// Shift 图标：拼写模式带「A」标记（3/4/5），直输模式用普通图标（0/1/2）
- (NSString *)shiftIconName {
    if (self.searchEnglishCell) {
        if (_alwaysCapsLock) {
            return @"shift_lock_5_icon";
        }
        return _isCapsLock ? @"shift_on_4_icon" : @"shift_off_3_icon";
    }
    if (_alwaysCapsLock) {
        return @"shift_lock_2_icon";
    }
    return _isCapsLock ? @"shift_on_1_icon" : @"shift_off_0_icon";
}

/// 长按 Shift 菜单项：显示可切换到的另一种模式（与 Android 一致）
- (NSString *)shiftMenuTitle {
    return self.searchEnglishCell ? @"直输模式" : @"拼写模式";
}

- (void)refreshShiftIcon {
    if (!_shiftButton) {
        return;
    }
    _shiftButton.model.imageName = [self shiftIconName];
    _shiftButton.model.chars = [self shiftMenuTitle];
    _shiftButton.model.charsAligment = 0;
    [_shiftButton setModel:_shiftButton.model];
}

/// 长按 Shift：提交当前组词（如有）后翻转拼写/直输模式并立即生效
- (void)toggleSpellModeFromShift {
    if (_candidateWords.count > 0) {
        [_engine selectCandidateAtIndex:0];
    } else if (_previewText.length > 0) {
        [_engine reset];
        [self finishWordCapital];
        _previewText = @"";
        _candidateWords = @[];
        [self.delegate keyboardView:self candidateWords:@[] pinyin:nil confirmingPinyin:@"" underLineRange:NSMakeRange(0, 0)];
    }
    BOOL enabled = !self.searchEnglishCell;
    [[YYILocalStorageManager share] setSearchEnglishCellEnabled:enabled];
    self.searchEnglishCell = enabled;
    [self refreshShiftIcon];
}

#pragma mark - Case

/// 把 Shift / 锁定 / 临时首字母大写状态同步给引擎，候选词、预输入与上屏文本据此改写大小写
- (void)updateEngineCharCase {
    if (_alwaysCapsLock) {
        _engine.charCase = YYIRimeCharCaseUpper;
    } else if (_isCapsLock || _wordCapital) {
        _engine.charCase = YYIRimeCharCaseCapitalize;
    } else {
        _engine.charCase = YYIRimeCharCaseLower;
    }
}

/// 当前词结束（上屏 / 清空编码 / 切换模式）：临时 Shift 复位，锁定大写保持
- (void)finishWordCapital {
    if (!_wordCapital) {
        return;
    }
    _wordCapital = NO;
    [self updateEngineCharCase];
}

#pragma mark - UIs
/*
   q w e r t y u i o p
   a s d f g h j k l
   ⬆️ z x c v b n m ⬅️
   🔢 🔢 🔢 🈳️ 🔢 🔢 🔍
 */
- (void)setupUI {
    self.backgroundColor = [UIColor clearColor];
    _dataArray = [NSMutableArray arrayWithArray:[YYISymbolManager getAllEnglishKeyboardSymbol]];
    [self.keyboardView registerButton:[YYIKeyButton class]];
    [self addSubview:self.keyboardView];
}

- (void)updateFrame {
    self.keyboardView.frame = self.bounds;
}

- (void)setReturnKeyType:(UIReturnKeyType)returnKeyType {
    [super setReturnKeyType:returnKeyType];

    switch (self.returnKeyType) {
        case UIReturnKeySend:
        case UIReturnKeySearch:
        case UIReturnKeyGo:
            _sendButton.model.highlightedImageName = nil;
            _sendButton.model.imageName = nil;
            [_sendButton setImage:nil forState:UIControlStateNormal];
            _sendButton.displayType = YYIKeyButtonTypeSend;
            [self changeButtonText];
            break;
        default:
            _sendButton.displayType = YYIKeyButtonTypeSend;
            break;
    }

}

#pragma mark - Actions
- (void)unlockShift {
    if (_isCapsLock) {
        self.isCapsLock = NO;
    }
}

- (void)doubleClick:(UITapGestureRecognizer *)tap {
    if (tap.state == UIGestureRecognizerStateEnded) {
        _alwaysCapsLock = YES;
        _wordCapital = YES;
        self.isCapsLock = YES;
        [self updateEngineCharCase];
        // 立即按新状态刷新候选与预输入大小写
        [_engine fetchResult];
    }
    [self refreshShiftIcon];
}

- (void)handleKeyButtonClick:(YYIKeyButton *)button {
    // 设置页或长按 Shift 改了拼写/直输开关后，按键时以存储为准
    [self syncSpellModeIfNeeded];
    YYISymbolsModel *model = button.model;
    if (model.keyAction == YYIKeyActionShift) {
        self.isCapsLock = !self.isCapsLock;
        // 打开 Shift 时临时首字母大写对整词生效，关闭（含解锁）时一起复位
        _wordCapital = self.isCapsLock;
        [self updateEngineCharCase];
        // 立即按新状态刷新候选与预输入大小写，不等下一次按键
        [_engine fetchResult];
        return;
    }
    switch (model.keyAction) {
        case YYIKeyActionToZh: {
            // 之前用的九键，仍然切换回九键
            YYIKeyAction actionType = YYIKeyActionToNineZh;
            switch ([YYIKeyboardLocalStorage share].chineseKeyboardType) {
                case YYIDefaultKeyboardTypeNineZh:
                    actionType = YYIKeyActionToNineZh;
                    break;
                case YYIDefaultKeyboardTypeFullZh:
                    actionType = YYIKeyActionToZh;
                    break;
                case YYIDefaultKeyboardTypeDoublePinyin:
                    actionType = YYIKeyActionToDoublePinyin;
                    break;
                case YYIDefaultKeyboardTypeLx17:
                    actionType = YYIKeyActionToLx17;
                    break;
                case YYIDefaultKeyboardTypeStroke:
                    actionType = YYIKeyActionToStroke;
                    break;
                default:
                    actionType = YYIKeyActionToNineZh;
                    break;
            }
            [self.delegate keyboardView:self shouldDoAction:actionType];

            break;
        }
        case YYIKeyActionCharacter: {
            // 大写锁定下，键入 字母大写 code
            if (model.code > 0) {
                int code = [model.code intValue] + (_isCapsLock ? 0 : 32);
                if (self.searchEnglishCell) {
                    [_engine inputKeyWithKeyCode:code];
                } else {
                    // 直输模式：按键直接上屏，不进引擎组词；清掉可能残留的组词与候选
                    if (_previewText.length > 0 || _candidateWords.count > 0) {
                        [_engine reset];
                        _previewText = @"";
                        _candidateWords = @[];
                        [self.delegate keyboardView:self candidateWords:@[] pinyin:nil confirmingPinyin:@"" underLineRange:NSMakeRange(0, 0)];
                    }
                    NSString *letter = [NSString stringWithFormat:@"%c", (char)code];
                    [self.delegate keyboardView:self confirmText:letter];
                }
            } else {
                if (_candidateWords.count > 0) {
                    [_engine selectCandidateAtIndex:0];
                }
                [self.delegate keyboardView:self confirmText:model.symbol];
            }

            break;
        }
        case YYIKeyActionSpace:
            if (_candidateWords.count > 0) {
                [_engine selectCandidateAtIndex:0];
            } else {
                [self.delegate keyboardView:self confirmText:@" "];
            }
            break;
        case YYIKeyActionDelete:
            if (_previewText.length > 0) {
                [_engine backspace];
                if (_previewText.length == 0) {
                    [self finishWordCapital];
                }
            } else {
                [self.delegate keyboardView:self shouldDoAction:YYIKeyActionDelete];
            }
            break;

        case YYIKeyActionSend:
            if (_previewText.length > 0) {
                [self.delegate keyboardView:self confirmText:_previewText];
                [_engine reset];
            } else {
                [self.delegate keyboardView:self shouldDoAction:YYIKeyActionSend];
            }

            break;
        case YYIKeyActionToNum:
        case YYIKeyActionToSymbol:
            if (_previewText.length > 0) {
                [self.delegate keyboardView:self confirmText:_previewText];
                [_engine reset];
            }
        default:
            [self.delegate keyboardView:self shouldDoAction:model.keyAction];
            break;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [self updateAutoCapsLock:self.inputVC.textDocumentProxy.documentContextBeforeInput];
    });

}

#pragma mark - Actions
- (void)changeButtonText {
    BOOL hasCandidateWords = ![NSString isEmpty:_previewText];
    switch (self.returnKeyType) {
        case UIReturnKeySend: {
            [_sendButton setTitle:hasCandidateWords ? @"确认" : @"发送" forState:UIControlStateNormal];
            break;
        }

        case UIReturnKeySearch: {
            [_sendButton setTitle:hasCandidateWords ? @"确认" : @"搜索" forState:UIControlStateNormal];
            break;
        }

        case UIReturnKeyGo: {
            [_sendButton setTitle:hasCandidateWords ? @"确认" : @"前往" forState:UIControlStateNormal];
            break;
        }
        default:
            break;
    }
}

- (void)updateAutoCapsLock:(NSString *)keyword {
    if (_alwaysCapsLock) {
        self.isCapsLock = YES;
        return;
    }
    // 自动首字母大写已移除：未锁定状态下每次输入后复位 Shift
    self.isCapsLock = NO;
}

#pragma mark - delegate
- (void)didFetchResult:(YYIRimeContext *)rimeContext
        candidateWords:(NSArray <NSString *> *)candidateWords
          onScreenText:(NSString *)onScreenText {
    _previewText = rimeContext.input;
    _candidateWords = [candidateWords copy];
    [self.delegate keyboardView:self candidateWords:candidateWords pinyin:nil confirmingPinyin:_previewText underLineRange:NSMakeRange(0, 0)];
    if (onScreenText != nil && [self.delegate respondsToSelector:@selector(keyboardView:confirmText:)]) {
        [self.delegate keyboardView:self confirmEnglishWord:onScreenText];
    }
    if (onScreenText.length > 0) {
        // 单词上屏即当前词结束：临时 Shift 复位，锁定大写保持
        [self finishWordCapital];
    }

}

- (void)fullKeyboardView:(YYIFullKeyboardView *)fullKeyboardView updateView:(__kindof UIView *)view atIndexPath:(NSIndexPath *)indexPath {
    YYIKeyButton *button = view;
    if (indexPath.section < _dataArray.count) {
        YYISymbolsModel *model = _dataArray[indexPath.section][indexPath.row];
        if (model.keyAction == YYIKeyActionShift) {
            // 图标随拼写/直输模式变化（3/4/5 与 0/1/2）；长按弹出单项菜单切换模式
            model.imageName = [self shiftIconName];
            model.chars = [self shiftMenuTitle];
            model.charsAligment = 0;
        }
        button.model = model;
        button.showTapBubble = self.keyboardBalloonShow;
        button.longPressTimeout = self.longPressTimeout;
        NSString *title = [button titleForState:UIControlStateNormal];
        [button setTitle:_isCapsLock ? [title uppercaseString] : [title lowercaseString] forState:UIControlStateNormal];
        [button.titleLabel setFont:[UIFont systemFontOfSize:model.displayType == 0 ? 20 : 18]];
        button.delegate = self.bubbleView;
        __weak typeof(self)wSelf = self;
        button.gestureComplete = ^(NSString *contet) {
            __strong typeof(wSelf)self = wSelf;
            if (model.keyAction == YYIKeyActionShift) {
                [self toggleSpellModeFromShift];
                return;
            }
            if (self->_candidateWords.count > 0) {
                [self->_engine selectCandidateAtIndex:0];
            }
            [wSelf.delegate keyboardView:self confirmText:contet];
        };
        // reloadData 会重复调用 updateView，先移除再添加，避免重复触发
        [button removeTarget:self action:@selector(handleKeyButtonClick:) forControlEvents:UIControlEventTouchUpInside];
        [button addTarget:self action:@selector(handleKeyButtonClick:) forControlEvents:UIControlEventTouchUpInside];
        button.spaceSwipeMoveCursor = self.spaceSwipeMoveCursor;
        button.spaceSwipeCursorSpeed = self.spaceSwipeCursorSpeed;
        button.spaceCursorMoveHandler = ^(NSInteger dir) {
            __strong typeof(wSelf)self = wSelf;
            [self.delegate keyboardView:self moveCursorBy:dir];
        };

        if (model.keyAction == YYIKeyActionShift) {
            if (_shiftButton != button) {
                [_shiftButton removeGestureRecognizer:self.doubleTap];
                _shiftButton = button;
                [_shiftButton addGestureRecognizer:self.doubleTap];
            }
        }
        if (model.keyAction == YYIKeyActionSend) {
            if (_sendButton != button) {
                _sendButton = button;
            }

        }
    }
}

- (UIView *)bubbleHostView {
    return self.hostView;
}

#pragma mark - setter && getter
- (void)setIsCapsLock:(BOOL)isCapsLock {
    if (_isCapsLock == isCapsLock) {
        return;
    }
    _isCapsLock = isCapsLock;
    if (!_isCapsLock) {
        _alwaysCapsLock = NO;
    }
    [self updateEngineCharCase];
    [_keyboardView reloadData];
}

- (YYIFullKeyboardView *)keyboardView {
    if (!_keyboardView) {
        _keyboardView = [[YYIFullKeyboardView alloc] init];
        _keyboardView.delegate = self;
    }
    return _keyboardView;
}

- (UITapGestureRecognizer *)doubleTap {
    if (!_doubleTap) {
        _doubleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(doubleClick:)];
        _doubleTap.numberOfTapsRequired = 2;
        _doubleTap.delaysTouchesEnded = NO;
        _doubleTap.delaysTouchesBegan = NO;

    }
    return _doubleTap;
}

- (void)setSearchEnglishCell:(BOOL)searchEnglishCell {
    BOOL changed = self.searchEnglishCell != searchEnglishCell;
    [super setSearchEnglishCell:searchEnglishCell];
    if (changed) {
        // 拼写/直输切换时清掉未上屏的组词与候选，并刷新 Shift 图标与长按菜单
        [_engine reset];
        _wordCapital = NO;
        [self updateEngineCharCase];
        _previewText = @"";
        _candidateWords = @[];
        [self.delegate keyboardView:self candidateWords:@[] pinyin:nil confirmingPinyin:@"" underLineRange:NSMakeRange(0, 0)];
        [_keyboardView reloadData];
    }
}

- (void)setKeyboardBalloonShow:(BOOL)keyboardBalloonShow {
    BOOL changed = self.keyboardBalloonShow != keyboardBalloonShow;
    [super setKeyboardBalloonShow:keyboardBalloonShow];
    if (changed) {
        [self applyKeyConfiguration];
    }
}

- (void)setLongPressTimeout:(NSInteger)longPressTimeout {
    NSInteger clamped = MIN(MAX(longPressTimeout, 100), 700);
    BOOL changed = self.longPressTimeout != clamped;
    [super setLongPressTimeout:clamped];
    if (changed) {
        [self applyKeyConfiguration];
    }
}

@end




