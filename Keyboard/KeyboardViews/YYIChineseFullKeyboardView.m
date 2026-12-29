//
//  YYIFullKeyboardView.m
//  Keyboard
//
//

#import "YYIChineseFullKeyboardView.h"
#import "YYISymbolManager.h"
#import "YYIKeyButton.h"
#import "UIColor+YYIColor.h"
#import "YYIFullKeyboardView.h"
#import "NSString+YYIHepler.h"
#import "YYIBubbleView.h"
#import "YYIRimeContext.h"
#import <YYIRime.h>
#import "YYILocalStorageManager.h"

static YYIRimeSchema YYIRimeSchemaForDoublePinyinSchema(NSString *schema) {
    if ([schema isEqualToString:@"natural"]) return YYIRimeSchemaDoublePinyinNatural;
    if ([schema isEqualToString:@"abc"]) return YYIRimeSchemaDoublePinyinAbc;
    if ([schema isEqualToString:@"mspy"]) return YYIRimeSchemaDoublePinyinMspy;
    if ([schema isEqualToString:@"sogou"]) return YYIRimeSchemaDoublePinyinSogou;
    if ([schema isEqualToString:@"ziguang"]) return YYIRimeSchemaDoublePinyinZiguang;
    return YYIRimeSchemaDoublePinyinFlypy;
}

// 与 Android KeyMnemonicPreset 一致，按 QWERTY 按键给出当前方案的韵母提示
static NSDictionary<NSString *, NSString *> *YYIDoublePinyinMnemonicMap(YYIRimeSchema schema) {
    switch (schema) {
        case YYIRimeSchemaDoublePinyinNatural:
            return @{@"Q": @"iu", @"W": @"ia ua", @"R": @"uan van", @"T": @"ue ve", @"Y": @"uai ing",
                     @"U": @"sh", @"I": @"ch", @"O": @"uo", @"P": @"un vn", @"S": @"iong ong",
                     @"D": @"iang uang", @"F": @"en", @"G": @"eng", @"H": @"ang", @"J": @"an",
                     @"K": @"ao", @"L": @"ai", @"Z": @"ei", @"X": @"ie", @"C": @"iao",
                     @"V": @"ui zh", @"B": @"ou", @"N": @"in", @"M": @"ian"};
        case YYIRimeSchemaDoublePinyinAbc:
            return @{@"Q": @"ei", @"W": @"ian", @"E": @"ch", @"R": @"iu er", @"T": @"iang uang",
                     @"Y": @"ing", @"O": @"uo", @"P": @"uan", @"A": @"zh", @"S": @"iong ong",
                     @"D": @"ia ua", @"F": @"en", @"G": @"eng", @"H": @"ang", @"J": @"an",
                     @"K": @"ao", @"L": @"ai", @"Z": @"iao", @"X": @"ie",
                     @"C": @"in uai", @"V": @"ve sh", @"B": @"ou", @"N": @"un", @"M": @"ue ui"};
        case YYIRimeSchemaDoublePinyinMspy:
            return @{@"Q": @"iu", @"W": @"ia ua", @"R": @"uan er", @"T": @"ue", @"Y": @"uai v",
                     @"U": @"sh", @"I": @"ch", @"O": @"uo", @"P": @"un", @"S": @"ong iong",
                     @"D": @"iang uang", @"F": @"en", @"G": @"eng", @"H": @"ang", @"J": @"an",
                     @"K": @"ao", @"L": @"ai", @"Z": @"ei", @"X": @"ie", @"C": @"iao",
                     @"V": @"ve ui zh", @"B": @"ou", @"N": @"in", @"M": @"ian"};
        case YYIRimeSchemaDoublePinyinSogou:
            return @{@"Q": @"iu", @"W": @"ia ua", @"R": @"uan er", @"T": @"ue ve", @"Y": @"uai v",
                     @"U": @"sh", @"I": @"ch", @"O": @"uo", @"P": @"un", @"S": @"ong iong",
                     @"D": @"iang uang", @"F": @"en", @"G": @"eng", @"H": @"ang", @"J": @"an",
                     @"K": @"ao", @"L": @"ai", @"Z": @"ei", @"X": @"ie", @"C": @"iao",
                     @"V": @"ui zh", @"B": @"ou", @"N": @"in", @"M": @"ian"};
        case YYIRimeSchemaDoublePinyinZiguang:
            return @{@"Q": @"ao", @"W": @"en", @"R": @"an", @"T": @"eng", @"Y": @"in uai",
                     @"U": @"zh", @"I": @"sh", @"O": @"uo", @"P": @"ai", @"A": @"ch",
                     @"S": @"ang", @"D": @"ie", @"F": @"ian", @"G": @"iang uang",
                     @"H": @"ong iong", @"J": @"iu er", @"K": @"ei", @"L": @"uan", @"Z": @"ou",
                     @"X": @"ia ua", @"B": @"iao", @"N": @"ui ve ue", @"M": @"un"};
        case YYIRimeSchemaDoublePinyinFlypy:
        default:
            return @{@"Q": @"iu", @"W": @"ei", @"R": @"uan van", @"T": @"ue ve", @"Y": @"un vn",
                     @"U": @"sh", @"I": @"ch", @"O": @"uo", @"P": @"ie", @"S": @"iong ong",
                     @"D": @"ai", @"F": @"en", @"G": @"eng", @"H": @"ang", @"J": @"an",
                     @"K": @"ing uai", @"L": @"iang uang", @"Z": @"ou", @"X": @"ia ua", @"C": @"ao",
                     @"V": @"ui zh", @"B": @"in", @"N": @"iao", @"M": @"ian"};
    }
}

@interface YYIChineseFullKeyboardView ()<YYIFullKeyboardViewDelegate, YYIRimeDelegate> {
    NSString *_previewText;
    NSString *_recommendWords;
    BOOL _needsInputModeSwitchKey; /// 全面屏的键盘，自带输入法切换按钮
    YYIKeyButton *_sendButton;
    NSArray <NSArray *> *_dataArray;

    YYIRime *_engine;
    YYIRimeSchema _schema;
    BOOL _mnemonicEnabled;
    NSDictionary<NSString *, NSString *> *_mnemonicMap;
}
@property (nonatomic, strong) YYIFullKeyboardView *keyboardView;
@end



@implementation YYIChineseFullKeyboardView
#pragma mark - overwrite
- (instancetype)init {
    return [self init:NO];
}

- (instancetype)init:(BOOL)needsInputModeSwitchKey {
    return [self initWithSchema:YYIRimeSchemaFullPinyin mnemonic:NO needsInputModeSwitchKey:needsInputModeSwitchKey];
}

- (instancetype)initDoublePinyin:(BOOL)needsInputModeSwitchKey {
    YYIKBSettingModel *setting = [[YYILocalStorageManager share] inputSetting];
    YYIRimeSchema schema = YYIRimeSchemaForDoublePinyinSchema(setting.doublePinyinSchema);
    return [self initWithSchema:schema mnemonic:setting.doublePinyinMnemonic needsInputModeSwitchKey:needsInputModeSwitchKey];
}

- (instancetype)initWithSchema:(YYIRimeSchema)schema
                      mnemonic:(BOOL)mnemonic
        needsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey {
    self = [super init];
    if (self) {
        _schema = schema;
        _mnemonicEnabled = mnemonic;
        _mnemonicMap = YYIDoublePinyinMnemonicMap(schema);
        _needsInputModeSwitchKey = needsInputModeSwitchKey;
        [self initData];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateFrame];
}

- (void)selectCandidateAt:(NSInteger)index {

    [_engine selectCandidateAtIndex:index];

}

- (BOOL)isUserDictCandidateAtIndex:(NSInteger)index {
    return [_engine isUserDictCandidateAtIndex:index];
}

- (BOOL)deleteUserDictCandidateAtIndex:(NSInteger)index {
    return [_engine deleteUserDictCandidateAtIndex:index];
}

- (void)reset {
    [_engine reset];
}

- (void)backDelete {
    [_engine backspace];
}

- (void)setNeedsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey {
    if (_needsInputModeSwitchKey == needsInputModeSwitchKey) {
        return;
    }
    _needsInputModeSwitchKey = needsInputModeSwitchKey;
    _dataArray = [NSMutableArray arrayWithArray:[YYISymbolManager allChineseKeyboardSymbol:_needsInputModeSwitchKey]];
    [self.keyboardView reloadData];
}

- (NSArray *)loadMoreCandidateWordsFromIndex:(NSInteger)index {
    return [_engine candidateListFromIndex:index];
}

- (void)inputTextDidChange:(NSString *)keyword {
    if (!self.showAssociateWords || _previewText.length > 0) {
        return;
    }
    NSArray *associateList = [_engine associateListForWord:keyword fromIndex:0];
    _recommendWords = associateList.firstObject;
    [self.delegate keyboardView:self candidateWords:associateList pinyin:nil confirmingPinyin:nil underLineRange:NSMakeRange(0, 0)];
}

#pragma mark - Data
- (void)initData {

    _engine = [[YYIRime alloc] initWithSchema:_schema];
    _engine.delegate = self;
    
    _dataArray = [NSMutableArray arrayWithArray:[YYISymbolManager allChineseKeyboardSymbol:_needsInputModeSwitchKey]];
    [self setupUI];

}

#pragma mark - UIs
- (void)setupUI {
    self.backgroundColor = [UIColor clearColor];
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

- (void)handleKeyButtonClick:(YYIKeyButton *)button {
    [self handleKeyboardModel:button.model];
}

- (void)handleKeyboardModel:(YYISymbolsModel *)model {

    switch (model.keyAction) {
        case YYIKeyActionParticiple: // 分词
            [_engine separateWord];

            break;
        case YYIKeyActionCharacter:
            if (model.code) { //
                [_engine inputKeyWithKeyCode:[model.code intValue]];
            } else {
                NSString *text = model.symbol;
                // 如果预览区无内容 说明_recommendWords 是引擎【联想】的词， 则无需拼接，直接上屏符号
                if (_previewText.length > 0 && _recommendWords.length > 0) {
                    text = [NSString stringWithFormat:@"%@%@", _recommendWords ? : @"", text];
                }

                [self.delegate keyboardView:self confirmText:text];
                [_engine reset];
            }
            break;
        case YYIKeyActionSpace: {
            if (_previewText.length > 0 && _recommendWords.length > 0) {
                [_engine selectCandidateAtIndex:0];
            } else if (self.spaceSelectedCandidateWords && _recommendWords.length > 0) {
                [_engine selectCandidateAtIndex:0];
            } else {
                [self.delegate keyboardView:self confirmText:@" "];
                [_engine reset];
            }
            break;
        }
        case YYIKeyActionDelete: {
            if (![_engine backspace]) {
                [self.delegate keyboardView:self shouldDoAction:YYIKeyActionDelete];
            }
            break;
        }
        case YYIKeyActionClear:
            if (self.returnKeyType == UIReturnKeySend && [NSString isEmpty:_previewText]) {
                [self.delegate keyboardView:self confirmText:@"\r"];
            } else {
                [_engine reset];
            }
            break;
        case YYIKeyActionSend:
            if (_previewText.length > 0) {
                // 如果预览区有内容，直接上屏输入内容
                [self.delegate keyboardView:self confirmText:[_previewText stringByReplacingOccurrencesOfString:@"\'" withString:@""]];
                [_engine reset];
            } else {
                [self.delegate keyboardView:self shouldDoAction:YYIKeyActionSend];
            }
            break;
            
        case YYIKeyActionToNum:
        case YYIKeyActionToSymbol:
            if (_previewText.length > 0) {
                [self.delegate keyboardView:self confirmText:[_previewText stringByReplacingOccurrencesOfString:@"\'" withString:@""]];
                [_engine reset];
            }
        default:
            [self.delegate keyboardView:self shouldDoAction:model.keyAction];
            break;
    }
}

- (void)handleCharacter:(NSString *)character {
    NSString *text = character;
    if (_previewText.length > 0 && _recommendWords.length > 0) {
        text = [NSString stringWithFormat:@"%@%@", _recommendWords ? : @"", text];
    }
    [self.delegate keyboardView:self confirmText:text];
    [_engine reset];
}
- (void)changeButtonText {
    BOOL hasCandidateWords = ![NSString isEmpty:_previewText];
//    [_clearButton setTitle:(self.returnKeyType == UIReturnKeySend && !hasCandidateWords) ? @"换行" : @"重输" forState:UIControlStateNormal];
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
#pragma mark - delegate

#pragma mark ---engine
- (void)didFetchResult:(YYIRimeContext *)rimeContext candidateWords:(NSArray<NSString *> *)candidateWords onScreenText:(NSString *)onScreenText {

    _previewText = [rimeContext.composition.preeditedText stringByReplacingOccurrencesOfString:@" " withString:@"\'"];
    _recommendWords = candidateWords.firstObject;

    [self.delegate keyboardView:self candidateWords:candidateWords pinyin:nil confirmingPinyin:_previewText underLineRange:NSMakeRange(0, 0)];


    if (onScreenText != nil && [self.delegate respondsToSelector:@selector(keyboardView:confirmText:)]) {
        [self.delegate keyboardView:self confirmText:onScreenText];

    }
}

- (void)applyMnemonicToModel:(YYISymbolsModel *)model {
    model.mnemonic = nil;
    if (!_mnemonicEnabled || model.keyAction != YYIKeyActionCharacter || model.symbol.length != 1) {
        return;
    }
    model.mnemonic = _mnemonicMap[[model.symbol uppercaseString]];
}

- (void)fullKeyboardView:(YYIFullKeyboardView *)fullKeyboardView updateView:(__kindof UIView *)view atIndexPath:(NSIndexPath *)indexPath {
    YYIKeyButton *button = view;
    if (indexPath.section < _dataArray.count) {
        YYISymbolsModel *model = _dataArray[indexPath.section][indexPath.row];
        [self applyMnemonicToModel:model];
        button.model = model;
        button.showTapBubble = self.keyboardBalloonShow;
        button.longPressTimeout = self.longPressTimeout;
        button.delegate = self.bubbleView;
        [button.titleLabel setFont:[UIFont systemFontOfSize:model.displayType == 0 ? 20 : 18]];
        [button addTarget:self action:@selector(handleKeyButtonClick:) forControlEvents:UIControlEventTouchUpInside];
        if (model.keyAction == YYIKeyActionNext) {
            self.nextButton = button;
        }
        if (model.keyAction == YYIKeyActionSend) {
            _sendButton = button;
        }
        __weak typeof(self)wSelf = self;
        button.gestureComplete = ^(NSString *contet) {
            [wSelf handleCharacter:contet];
        };
        button.spaceSwipeMoveCursor = self.spaceSwipeMoveCursor;
        button.spaceSwipeCursorSpeed = self.spaceSwipeCursorSpeed;
        button.spaceCursorMoveHandler = ^(NSInteger dir) {
            [wSelf.delegate keyboardView:wSelf moveCursorBy:dir];
        };
    }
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

#pragma mark - setter && getter
- (YYIFullKeyboardView *)keyboardView {
    if (!_keyboardView) {
        _keyboardView = [[YYIFullKeyboardView alloc] init];
        _keyboardView.delegate = self;
    }
    return _keyboardView;
}
- (void)setShowAssociateWords:(BOOL)showAssociateWords {
    [super setShowAssociateWords:showAssociateWords];
    _engine.showAssociateWords = showAssociateWords;
}

- (void)setShowEmoji:(BOOL)showEmoji {
    [super setShowEmoji:showEmoji];
    _engine.showEmoji = showEmoji;
}

- (void)setTraditionalInput:(BOOL)traditionalInput {
    [super setTraditionalInput:traditionalInput];
    _engine.traditionalInput = traditionalInput;
}

- (void)setExtendedCharset:(BOOL)extendedCharset {
    [super setExtendedCharset:extendedCharset];
    _engine.extendedCharset = extendedCharset;
}

- (void)setCnEnInput:(BOOL)cnEnInput {
    [super setCnEnInput:cnEnInput];
    _engine.cnEnInput = cnEnInput;
}

- (void)setDatePredict:(BOOL)datePredict {
    [super setDatePredict:datePredict];
    _engine.datePredict = datePredict;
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
