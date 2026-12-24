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

@interface YYIEnglishFullKeyboardView ()<YYIFullKeyboardViewDelegate, YYIRimeDelegate> {
    BOOL _needsInputModeSwitchKey; /// 全面屏的键盘，自带输入法切换按钮
    BOOL _isCapsLock;
    YYIKeyButton *_shiftButton;
    YYIKeyButton *_sendButton;

    BOOL _autoShift;
    BOOL _alwaysCapsLock;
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
    [self updateFrame];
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
}

- (void)backDelete {
    [_engine backspace];
}

#pragma mark - Data
- (void)initData {
    _engine = [[YYIRime alloc] initWithSchema:YYIRimeSchemaEnglish];
    _engine.delegate = self;
    _autoShift = self.autoCapsLock;
    _isCapsLock = self.autoCapsLock;

    [self setupUI];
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
        self.isCapsLock = YES;
    }
    if (_alwaysCapsLock) {
        _shiftButton.model.imageName = @"shift_lock_2_icon";
    } else {
        _shiftButton.model.imageName = _isCapsLock ? @"shift_on_1_icon" : @"shift_off_0_icon";
    }
}

- (void)handleKeyButtonClick:(YYIKeyButton *)button {
    YYISymbolsModel *model = button.model;
    if (model.keyAction == YYIKeyActionShift) {
        self.isCapsLock = !self.isCapsLock;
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
                [_engine inputKeyWithKeyCode:[model.code intValue] + (_isCapsLock ? 0 : 32)];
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
    if (_previewText.length > 0) {
        self.isCapsLock = NO;
        return;
    }
    if (keyword.length == 0) {
        self.isCapsLock = _autoShift;
    } else {
        NSError *error = nil;
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"[。.\?？!！\n][ ]*$" options:NSRegularExpressionCaseInsensitive error:&error];
        NSArray<NSTextCheckingResult *> *result = [regex matchesInString:keyword options:0 range:NSMakeRange(0, keyword.length)];
        self.isCapsLock = result.count > 0 && _autoShift;
    }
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

}

- (void)fullKeyboardView:(YYIFullKeyboardView *)fullKeyboardView updateView:(__kindof UIView *)view atIndexPath:(NSIndexPath *)indexPath {
    YYIKeyButton *button = view;
    if (indexPath.section < _dataArray.count) {
        YYISymbolsModel *model = _dataArray[indexPath.section][indexPath.row];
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
            if (self->_candidateWords.count > 0) {
                [self->_engine selectCandidateAtIndex:0];
            }
            [wSelf.delegate keyboardView:self confirmText:contet];
        };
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

        if (_alwaysCapsLock) {
            _shiftButton.model.imageName = @"shift_lock_2_icon";
        } else {
            _shiftButton.model.imageName = _isCapsLock ? @"shift_on_1_icon" : @"shift_off_0_icon";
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

- (void)setAutoCapsLock:(BOOL)autoCapsLock {
    [super setAutoCapsLock:autoCapsLock];
    _autoShift = autoCapsLock;
    _isCapsLock = autoCapsLock;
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




