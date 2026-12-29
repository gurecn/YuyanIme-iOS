
//
//  YYINineKeyboardView.m
//  Keyboard
//
//

#import "YYIChineseNineKeyboardView.h"
#import "YYISymbolManager.h"
#import "YYINineGridView.h"
#import "YYIVerticalScrollView.h"
#import "YYIDividedLayoutView.h"
#import "UIColor+YYIColor.h"
#import "YYILocalStorageManager.h"
#import "YYIKeyButton.h"
#import "NSString+YYIHepler.h"
#import "YYIBubbleView.h"
#import <YYIChineseT9Engine.h>
#import "YYIKeyboardFeedbackManager.h"

@interface YYIChineseNineKeyboardView ()<YYINineGridViewDelegate, YYIVerticalScrollViewDelegate, YYIDividedLayoutViewDelegate, YYIChineseT9EngineDelegate> {
    YYIChineseT9Engine *_engine;

    // 拼音预览
    NSString *_previewText;

    // 推荐词，第一个候选词
    NSString *_recommendWords;

    // 候选拼音，在左侧显示
    NSArray *_pinyinWords;
    BOOL _needsInputModeSwitchKey;
    
    YYIKeyButton *_sendButton;
    UIButton *_clearButton;

    YYINineChineseModel *_dataModel;
    YYIKeyboardType _keyboardType;
    BOOL _showMnemonic;
}
@property (nonatomic, strong) YYIVerticalScrollView *leftKeysView;
@property (nonatomic, strong) YYINineGridView *mainKeysView;
@property (nonatomic, strong) YYIDividedLayoutView *rightKeysView;
@property (nonatomic, strong) YYIDividedLayoutView *bottomKeysView;
@end

@implementation YYIChineseNineKeyboardView
- (instancetype)init {
    return [self init:NO];
}

- (instancetype)init:(BOOL)needsInputModeSwitchKey {
    return [self initWithKeyboardType:YYIKeyboardTypeNineZh needsInputModeSwitchKey:needsInputModeSwitchKey];
}

- (instancetype)initWithKeyboardType:(YYIKeyboardType)type needsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey {
    self = [super init];
    if (self) {
        _keyboardType = type;
        _needsInputModeSwitchKey = needsInputModeSwitchKey;
        [self initData];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateFrame];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self updateLeftKeysViewShadowColor];
        }
    }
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

- (void)selectedPinyinAtIndex:(NSInteger)index {
    [_engine selectPinyinAtIndex:index];
}

- (void)setNeedsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey {
    if (_needsInputModeSwitchKey == needsInputModeSwitchKey) {
        return;
    }
    _needsInputModeSwitchKey = needsInputModeSwitchKey;

    [self loadDataModel];
    [self reloadAllKeys];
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

- (void)setBubbleView:(YYIBubbleView *)bubbleView {
    [super setBubbleView:bubbleView];
    [self applyKeyConfiguration];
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
    _engine = [self engineForKeyboardType:_keyboardType];
    _engine.delegate = self;

    _showMnemonic = [[[YYILocalStorageManager share] inputSetting] doublePinyinMnemonic];

    [self loadDataModel];
    [self setupUI];
}

- (void)reloadAllKeys {
    [_mainKeysView reloadData];
    [_bottomKeysView reloadData];
    [_leftKeysView reloadData];
    [_rightKeysView reloadData];
}

- (YYIChineseT9Engine *)engineForKeyboardType:(YYIKeyboardType)type {
    switch (type) {
        case YYIKeyboardTypeStroke:
            return [[YYIChineseT9Engine alloc] initWithSchema:YYIRimeSchemaStroke rawPreedit:YES];
        case YYIKeyboardTypeLx17:
            return [[YYIChineseT9Engine alloc] initWithSchema:YYIRimeSchemaDoublePinyinLs17 rawPreedit:YES];
        default:
            return [[YYIChineseT9Engine alloc] init];
    }
}

- (void)loadDataModel {
    switch (_keyboardType) {
        case YYIKeyboardTypeStroke:
            _dataModel = [YYISymbolManager strokeKeyboardSymbolWithSwitchKey:_needsInputModeSwitchKey];
            break;
        case YYIKeyboardTypeLx17:
            _dataModel = [YYISymbolManager lx17KeyboardSymbolWithSwitchKey:_needsInputModeSwitchKey];
            break;
        default:
            _dataModel = [YYISymbolManager nineChineseKeyboardSymbolWithSwitchKey:_needsInputModeSwitchKey];
            break;
    }

    if (!_showMnemonic) {
        for (YYISymbolsModel *model in _dataModel.inputs) {
            model.mnemonic = nil;
        }
    }

    BOOL isLx17 = _keyboardType == YYIKeyboardTypeLx17;
    _mainKeysView.rows = 3;
    _mainKeysView.columns = isLx17 ? 6 : 3;
    _mainKeysView.itemCount = _dataModel.inputs.count;
    _mainKeysView.rowSpace = isLx17 ? 4 : 6;
    _mainKeysView.columnSpace = 5;
}

- (BOOL)hasRightColumn {
    return _keyboardType != YYIKeyboardTypeLx17;
}

- (BOOL)hasLeftColumn {
    return _keyboardType != YYIKeyboardTypeLx17 || self.lx17WithLeftPrefix;
}

- (BOOL)showsCandidatePinyin {
    return [self hasLeftColumn];
}

#pragma mark - UIs

- (void)setupUI {
    self.backgroundColor = [UIColor clearColor];
    [self addSubview:self.leftKeysView];
    self.leftKeysView.hidden = ![self hasLeftColumn];
    if ([self hasRightColumn]) {
        [self addSubview:self.rightKeysView];
    }
    [self addSubview:self.mainKeysView];
    [self addSubview:self.bottomKeysView];

    self.leftKeysView.delegate = self;
    self.mainKeysView.delegate = self;
    if ([self hasRightColumn]) {
        self.rightKeysView.delegate = self;
    }
    self.bottomKeysView.delegate = self;
}

- (void)applyKeyConfigurationToContainer:(UIView *)container {
    for (UIView *view in container.subviews) {
        if (![view isKindOfClass:[YYIKeyButton class]]) {
            continue;
        }
        YYIKeyButton *button = (YYIKeyButton *)view;
        button.delegate = self.bubbleView;
        button.showTapBubble = self.keyboardBalloonShow;
        button.longPressTimeout = self.longPressTimeout;
    }
}

- (void)applyKeyConfiguration {
    [self applyKeyConfigurationToContainer:_mainKeysView];
    [self applyKeyConfigurationToContainer:_bottomKeysView];
    [self applyKeyConfigurationToContainer:_rightKeysView];
}

- (void)updateFrame {
    CGFloat verticalPadding = 6;
    CGFloat horizontalPadding = 4;
    CGFloat columnSpace = 4;
    CGFloat rowSpace = 6;

    CGFloat rowHeight = (CGRectGetHeight(self.bounds) - columnSpace * 3 - verticalPadding * 2) / 4;
    CGFloat sideWidth = (CGRectGetWidth(self.bounds) - rowSpace * 4 - horizontalPadding * 2) / 6;
    CGFloat mainKeysHeight = CGRectGetHeight(self.bounds) - verticalPadding * 2 - rowHeight - columnSpace;

    BOOL withSwitch = _needsInputModeSwitchKey;
    BOOL hasRight = [self hasRightColumn];
    BOOL hasLeft = [self hasLeftColumn];

    self.leftKeysView.hidden = !hasLeft;
    CGFloat leftHeight = withSwitch ? mainKeysHeight : CGRectGetHeight(self.bounds) - verticalPadding * 2;
    self.leftKeysView.frame = CGRectMake(horizontalPadding, verticalPadding, sideWidth, leftHeight);
    self.leftKeysView.rowHeight = leftHeight / (withSwitch ? 4 : 5);

    CGFloat mainX;
    CGFloat mainWidth;
    if (hasLeft) {
        mainX = CGRectGetMaxX(self.leftKeysView.frame) + rowSpace;
        mainWidth = CGRectGetWidth(self.bounds) - (sideWidth + rowSpace + horizontalPadding) * 2;
        if (!hasRight) {
            // 乱序17 没有右侧功能列，把这部分宽度让给主键盘
            mainWidth += sideWidth + rowSpace;
        }
    } else {
        mainX = horizontalPadding;
        mainWidth = CGRectGetWidth(self.bounds) - horizontalPadding * 2;
    }
    self.mainKeysView.frame = CGRectMake(mainX, verticalPadding, mainWidth, mainKeysHeight);

    self.rightKeysView.hidden = !hasRight;
    if (hasRight) {
        self.rightKeysView.frame = CGRectMake(CGRectGetMaxX(self.mainKeysView.frame) + rowSpace, verticalPadding, sideWidth, mainKeysHeight);
    }

    if (withSwitch) {
        self.bottomKeysView.frame = CGRectMake(horizontalPadding, CGRectGetMaxY(self.mainKeysView.frame) + columnSpace, CGRectGetWidth(self.bounds) - 2 * horizontalPadding, rowHeight);
    } else if (hasRight) {
        self.bottomKeysView.frame = CGRectMake(CGRectGetMinX(self.mainKeysView.frame), CGRectGetMaxY(self.mainKeysView.frame) + columnSpace, CGRectGetWidth(self.mainKeysView.bounds) + sideWidth + rowSpace, rowHeight);
    } else {
        self.bottomKeysView.frame = CGRectMake(CGRectGetMinX(self.mainKeysView.frame), CGRectGetMaxY(self.mainKeysView.frame) + columnSpace, CGRectGetWidth(self.mainKeysView.bounds), rowHeight);
    }
}

#pragma mark - Actions
- (void)changeButtonText {
    BOOL hasCandidateWords = ![NSString isEmpty:_previewText];
    [_clearButton setTitle:(self.returnKeyType == UIReturnKeySend && !hasCandidateWords) ? @"换行" : @"重输" forState:UIControlStateNormal];
    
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

#pragma mark - Actions

- (void)handleKeyButtonClick:(YYIKeyButton *)button {
    [self handleKeyboardModel:button.model];
}

- (void)handleKeyboardModel:(YYISymbolsModel *)model {
    switch (model.keyAction) {
        case YYIKeyActionParticiple: // 分词
            if (_previewText.length > 0) {
                [_engine separateWord];
            }
            break;
        case YYIKeyActionCharacter:
            if (model.code) { //
                NSString *keyString = model.inputKey.length > 0 ? model.inputKey : model.subSymbol;
                // 乱序17 的拼写码是大写末码，schema 只匹配大写输入，小写会被当成单字简拼
                if (_keyboardType == YYIKeyboardTypeLx17) {
                    keyString = [keyString uppercaseString];
                }
                [_engine inputKeyWithKeyString:keyString ? : @""];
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
        case YYIKeyActionSpace:
            if (_previewText.length > 0 && _recommendWords.length > 0) {
                [_engine selectCandidateAtIndex:0];
            } else if (self.spaceSelectedCandidateWords && _recommendWords.length > 0) {
                [_engine selectCandidateAtIndex:0];
            } else {
                [self.delegate keyboardView:self confirmText:@" "];
                [_engine reset];
            }

            break;
        case YYIKeyActionDelete:
            if (![_engine backspace]) {
                [self.delegate keyboardView:self shouldDoAction:YYIKeyActionDelete];
            }
            break;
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


- (YYIKeyButton *)buttonWithModel:(YYISymbolsModel *)model {
    model.fontSize = 18;
    YYIKeyButton *button = [YYIKeyButton buttonWithType:UIButtonTypeCustom];
    button.model = model;
    button.showTapBubble = self.keyboardBalloonShow;
    button.longPressTimeout = self.longPressTimeout;

    [button.titleLabel setFont:[UIFont systemFontOfSize:20]];
    [button addTarget:self action:@selector(handleKeyButtonClick:) forControlEvents:UIControlEventTouchUpInside];
    if (model.keyAction == YYIKeyActionNext) {
        self.nextButton = button;
    }
    if (model.keyAction == YYIKeyActionSend) {
        _sendButton = button;
    }
    
    if (model.keyAction == YYIKeyActionClear) {
        _clearButton = button;
    }
    button.delegate = self.bubbleView;
    __weak typeof(self)wSelf = self;
    button.gestureComplete = ^(NSString *contet) {
        [wSelf handleCharacter:contet];
    };
    button.spaceSwipeMoveCursor = self.spaceSwipeMoveCursor;
    button.spaceSwipeCursorSpeed = self.spaceSwipeCursorSpeed;
    button.spaceCursorMoveHandler = ^(NSInteger dir) {
        [wSelf.delegate keyboardView:wSelf moveCursorBy:dir];
    };
    return button;
}

#pragma mark - delegate
#pragma mark ---YYINineGridViewDelegate
- (__kindof UIView *)nineGridView:(YYINineGridView *)nineGridView itemAtIndex:(NSInteger)index {
    if (index >= _dataModel.inputs.count) {
        return nil;
    }
    YYISymbolsModel *model = _dataModel.inputs[index];
    YYIKeyButton *button = [self buttonWithModel:model];

    CGFloat fontSize = 18;
    if (_keyboardType == YYIKeyboardTypeLx17) {
        fontSize = 15;
    } else if (_keyboardType == YYIKeyboardTypeStroke) {
        fontSize = 22;
    }
    [button.titleLabel setFont:[UIFont fontWithName:@"PingFangSC-Regular" size:fontSize]];
    return button;
}

#pragma mark ---YYIDividedLayoutView

- (__kindof UIView *)dividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView itemViewAtIndex:(NSInteger)index {
    NSArray *array;
    if (dividedLayoutView == self.rightKeysView) {
        array = _dataModel.rightKeys;

    } else if (dividedLayoutView == self.bottomKeysView) {
        array = _dataModel.bottomKeys;
    }

    if (index >= array.count) {
        return nil;
    }
    YYISymbolsModel *model = array[index];

    return [self buttonWithModel:model];
}

- (NSInteger)numberForDividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView {
    if (dividedLayoutView == self.rightKeysView) {
        return _dataModel.rightKeys.count;
    } else if (dividedLayoutView == self.bottomKeysView) {
        return _dataModel.bottomKeys.count;
    }
    return 0;
}

- (NSArray<NSNumber *> *)itemSizeForDividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView {
    if (dividedLayoutView != _bottomKeysView) {
        return nil;
    }
    if (_keyboardType == YYIKeyboardTypeLx17) {
        // 地球、符、123、空格、中/英、发送
        return _needsInputModeSwitchKey ? @[@0.12, @0.12, @0.12, @0.34, @0.12, @0.18]
                                        : @[@0.14, @0.14, @0.4, @0.14, @0.18];
    }
    return _needsInputModeSwitchKey ? @[@0.12, @0.12, @0.44, @0.12, @0.2] : @[@0.16, @0.45, @0.16, @0.23];
}

#pragma mark ---YYIVerticalScrollViewDelegate
- (BOOL)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath {
    [[YYIKeyboardFeedbackManager share] play];
    return YES;
}
- (void)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView didSelectedAtIndex:(NSInteger)index {
    
    if (_pinyinWords.count > 0) { // 选拼音
        if (index < _pinyinWords.count) {
            [_engine selectPinyinAtIndex:index];
        }
    } else { // 选标点符号
        if (index >= _dataModel.punctuations.count) {
            return;
        }
        [_engine reset];
        NSString *text = _dataModel.punctuations[index].symbol;
        [self.delegate keyboardView:self confirmText:text];

    }

}

- (NSInteger)verticalScrollViewNumerOfItem:(YYIVerticalScrollView *)verticalScrollView {
    if (_pinyinWords.count > 0) {
        return _pinyinWords.count;
    } else {
        return _dataModel.punctuations.count;
    }

}

- (NSString *)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView textAtIndex:(NSInteger)index {
    if (_pinyinWords.count > 0) { // 选拼音
        if (index < _pinyinWords.count) {
            return _pinyinWords[index];
        }
    } else {
        if (index < _dataModel.punctuations.count) {
            YYISymbolsModel *model = _dataModel.punctuations[index];
            NSString *text = model.symbol;
            if (model.isFullWidth) {
                text = [@" " stringByAppendingString:text];
            }
            return text;
        }
    }

    return nil;
}

#pragma mark ---YYIChineseT9EngineDelegate

- (void)didFetchResult:(YYIRimeContext *)rimeContext
        candidateWords:(NSArray <NSString *> *)candidateWords
           pinyinWords:(NSArray *)pinyinWords
        underLineRange:(NSRange)underLineRange
        confirmingText:(NSString *)confirmingText
          onScreenText:(NSString *)onScreenText {
    _previewText = confirmingText;
    _pinyinWords = pinyinWords;

    _recommendWords = candidateWords.firstObject;
    _leftKeysView.isPinyin = pinyinWords.count > 0;

    [self.delegate keyboardView:self candidateWords:candidateWords pinyin:pinyinWords confirmingPinyin:_previewText underLineRange:underLineRange];


    if (onScreenText != nil && [self.delegate respondsToSelector:@selector(keyboardView:confirmText:)]) {
        [self.delegate keyboardView:self confirmText:onScreenText];

    }

    [self changeButtonText];
    [_leftKeysView reloadData];
}
#pragma mark - setter && getter
- (YYIVerticalScrollView *)leftKeysView {
    if (!_leftKeysView) {
        _leftKeysView = [[YYIVerticalScrollView alloc] init];
        _leftKeysView.layer.cornerRadius = 6;
        _leftKeysView.layer.shadowOffset = CGSizeMake(0, 1.5);
        _leftKeysView.layer.shadowRadius = 0;
        _leftKeysView.layer.shadowOpacity = 0.9;
        [self updateLeftKeysViewShadowColor];
        _leftKeysView.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#B4B6BA" darkHexString:@"#2E2E30"];
        _leftKeysView.separatorColor = [UIColor yyi_colorWithLightHexString:@"#999999" darkHexString:@"#48484A"];
        _leftKeysView.separatorInset = UIEdgeInsetsMake(0, 6, 0, 6);
    }
    return _leftKeysView;
}

- (void)updateLeftKeysViewShadowColor {
    UIColor *shadowColor = [UIColor yyi_colorWithLightColor:[UIColor yyi_colorWithHexString:@"#888888"] darkColor:[UIColor clearColor]];
    if (@available(iOS 13.0, *)) {
        shadowColor = [shadowColor resolvedColorWithTraitCollection:self.traitCollection];
    }
    _leftKeysView.layer.shadowColor = shadowColor.CGColor;
}

- (YYINineGridView *)mainKeysView {
    if (!_mainKeysView) {
        _mainKeysView = [[YYINineGridView alloc] init];
    }
    return _mainKeysView;
}

- (YYIDividedLayoutView *)rightKeysView {
    if (!_rightKeysView) {
        _rightKeysView = [[YYIDividedLayoutView alloc] init];
    }
    return _rightKeysView;
}

- (YYIDividedLayoutView *)bottomKeysView {
    if (!_bottomKeysView) {
        _bottomKeysView = [[YYIDividedLayoutView alloc] init];
        _bottomKeysView.rowSpace = 6;
        _bottomKeysView.direction = YYIDividedLayoutDirectionHorizontal;
    }
    return _bottomKeysView;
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

- (void)setLx17WithLeftPrefix:(BOOL)lx17WithLeftPrefix {
    BOOL changed = self.lx17WithLeftPrefix != lx17WithLeftPrefix;
    [super setLx17WithLeftPrefix:lx17WithLeftPrefix];
    if (!changed) {
        return;
    }
    _leftKeysView.hidden = ![self hasLeftColumn];
    if (!CGRectIsEmpty(self.bounds)) {
        [self updateFrame];
    } else {
        [self setNeedsLayout];
    }
    [_leftKeysView reloadData];
}

@end
