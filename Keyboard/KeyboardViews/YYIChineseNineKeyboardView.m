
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

    _dataModel = [YYISymbolManager nineChineseKeyboardSymbolWithSwitchKey:_needsInputModeSwitchKey];

    [_mainKeysView reloadData];
    [_bottomKeysView reloadData];
    [_leftKeysView reloadData];
    [_rightKeysView reloadData];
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
    [_mainKeysView reloadData];
    [_bottomKeysView reloadData];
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

    _engine = [[YYIChineseT9Engine alloc] init];
    _engine.delegate = self;

    _dataModel = [YYISymbolManager nineChineseKeyboardSymbolWithSwitchKey:_needsInputModeSwitchKey];

    [self setupUI];

}

#pragma mark - UIs

- (void)setupUI {
    self.backgroundColor = [UIColor yyi_colorWithHexString:@"#D5D8DC"];
    [self addSubview:self.leftKeysView];
    [self addSubview:self.rightKeysView];
    [self addSubview:self.mainKeysView];
    [self addSubview:self.bottomKeysView];
}

- (void)updateFrame {
    CGFloat verticalPadding = 6;
    CGFloat horizontalPadding = 4;
    CGFloat columnSpace = 4;
    CGFloat rowSpace = 6;


    CGFloat rowHeight = (CGRectGetHeight(self.bounds) - columnSpace * 3 - verticalPadding * 2) / 4;
    CGFloat sideWidth = (CGRectGetWidth(self.bounds) - rowSpace * 4 - horizontalPadding * 2) / 6;
    CGFloat mainKeysHeight = CGRectGetHeight(self.bounds) - verticalPadding * 2 - rowHeight - columnSpace;
    if (_needsInputModeSwitchKey) {
        self.leftKeysView.frame = CGRectMake(horizontalPadding, verticalPadding, sideWidth, CGRectGetHeight(self.bounds) - verticalPadding * 2 - rowHeight - columnSpace);
        self.leftKeysView.rowHeight = CGRectGetHeight(self.leftKeysView.bounds)/ 4;
        self.mainKeysView.frame = CGRectMake(CGRectGetMaxX(self.leftKeysView.frame) + rowSpace, verticalPadding, CGRectGetWidth(self.bounds) - (sideWidth + rowSpace + horizontalPadding) * 2, mainKeysHeight);

        self.rightKeysView.frame = CGRectMake(CGRectGetMaxX(self.mainKeysView.frame) + rowSpace, verticalPadding, sideWidth, CGRectGetHeight(self.mainKeysView.bounds));

        self.bottomKeysView.frame = CGRectMake(horizontalPadding, CGRectGetMaxY(self.mainKeysView.frame) + columnSpace, CGRectGetWidth(self.bounds) - 2 * horizontalPadding, rowHeight);
    } else {
        self.leftKeysView.frame = CGRectMake(horizontalPadding, verticalPadding, sideWidth, CGRectGetHeight(self.bounds) - verticalPadding * 2);
        self.leftKeysView.rowHeight = CGRectGetHeight(self.leftKeysView.bounds)/ 5;
        self.mainKeysView.frame = CGRectMake(CGRectGetMaxX(self.leftKeysView.frame) + rowSpace, verticalPadding, CGRectGetWidth(self.bounds) - (sideWidth + rowSpace + horizontalPadding) * 2, mainKeysHeight);

        self.rightKeysView.frame = CGRectMake(CGRectGetMaxX(self.mainKeysView.frame) + rowSpace, verticalPadding, sideWidth, CGRectGetHeight(self.mainKeysView.bounds));
        self.bottomKeysView.frame = CGRectMake(CGRectGetMinX(self.mainKeysView.frame), CGRectGetMaxY(self.mainKeysView.frame) + columnSpace, CGRectGetWidth(self.mainKeysView.bounds) + sideWidth + rowSpace, rowHeight);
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
                [_engine inputKeyWithKeyString:model.subSymbol];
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
    [button.titleLabel setFont:[UIFont fontWithName:@"PingFangSC-Regular" size:18]];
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
    if (dividedLayoutView == _bottomKeysView) {
        return _needsInputModeSwitchKey ? @[@0.12, @0.12, @0.44, @0.12, @0.2] : @[@0.16, @0.45, @0.16, @0.23];
    }
    return nil;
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
        _leftKeysView.layer.shadowColor = [UIColor yyi_colorWithHexString:@"#888888"].CGColor;
        _leftKeysView.delegate = self;
        _leftKeysView.backgroundColor = [UIColor yyi_colorWithHexString:@"#B4B6BA"];
        _leftKeysView.separatorColor = [UIColor yyi_colorWithHexString:@"#999999"];
        _leftKeysView.separatorInset = UIEdgeInsetsMake(0, 6, 0, 6);
    }
    return _leftKeysView;
}

- (YYINineGridView *)mainKeysView {
    if (!_mainKeysView) {
        _mainKeysView = [[YYINineGridView alloc] init];
        _mainKeysView.delegate = self;

    }
    return _mainKeysView;
}

- (YYIDividedLayoutView *)rightKeysView {
    if (!_rightKeysView) {
        _rightKeysView = [[YYIDividedLayoutView alloc] init];
        _rightKeysView.delegate = self;
    }
    return _rightKeysView;
}

- (YYIDividedLayoutView *)bottomKeysView {
    if (!_bottomKeysView) {
        _bottomKeysView = [[YYIDividedLayoutView alloc] init];
        _bottomKeysView.delegate = self;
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

- (void)setCnEnInput:(BOOL)cnEnInput {
    [super setCnEnInput:cnEnInput];
    _engine.cnEnInput = cnEnInput;
}

- (void)setDatePredict:(BOOL)datePredict {
    [super setDatePredict:datePredict];
    _engine.datePredict = datePredict;
}

@end
