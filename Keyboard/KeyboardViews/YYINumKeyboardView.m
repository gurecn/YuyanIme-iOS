//
//  YYINumKeyboardView.m
//  Keyboard
//
//

#import "YYINumKeyboardView.h"
#import "YYINineGridView.h"
#import "YYIVerticalScrollView.h"
#import "YYIDividedLayoutView.h"
#import "YYISymbolManager.h"
#import "YYIKeyButton.h"
#import "UIColor+YYIColor.h"
#import "YYIKeyboardFeedbackManager.h"
#import <YYIRime.h>

@interface YYINumKeyboardView () <YYINineGridViewDelegate, YYIVerticalScrollViewDelegate, YYIDividedLayoutViewDelegate> {
    NSArray *_punctuations;
    NSArray <NSNumber *> *_rightActions;
    NSArray <NSNumber *> *_bottomActions;
    YYINineNumberModel *_dataModel;
    NSArray<NSString *> *_expressionCandidates;

}
@property (nonatomic, strong) YYIVerticalScrollView *leftKeysView;
@property (nonatomic, strong) YYINineGridView *mainKeysView;
@property (nonatomic, strong) YYIDividedLayoutView *rightKeysView;
@property (nonatomic, strong) YYIDividedLayoutView *bottomKeysView;
@end

@implementation YYINumKeyboardView
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self initData];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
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

#pragma mark - Data
- (void)initData {

    _dataModel = [YYISymbolManager getNineNumberKeyboardSymbol];
    [self setupUI];
}

#pragma mark - UIs
- (void)setupUI {
    self.backgroundColor = [UIColor clearColor];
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

    self.leftKeysView.frame = CGRectMake(horizontalPadding, verticalPadding, sideWidth, CGRectGetHeight(self.bounds) - verticalPadding * 2);
    self.leftKeysView.rowHeight = CGRectGetHeight(self.leftKeysView.bounds)/ 5;
    self.mainKeysView.frame = CGRectMake(CGRectGetMaxX(self.leftKeysView.frame) + rowSpace, verticalPadding, CGRectGetWidth(self.bounds) - 2 * horizontalPadding - (sideWidth + rowSpace) * 2, mainKeysHeight);
    self.rightKeysView.frame = CGRectMake(CGRectGetMaxX(self.mainKeysView.frame) + rowSpace, verticalPadding, sideWidth, CGRectGetHeight(self.bounds) - 2 * verticalPadding);
    self.bottomKeysView.frame = CGRectMake(horizontalPadding + rowSpace + sideWidth, CGRectGetMaxY(self.mainKeysView.frame) + columnSpace, CGRectGetWidth(self.mainKeysView.frame), rowHeight);

}

#pragma mark - Actions

- (void)handleKeyButtonClick:(YYIKeyButton *)button {
    if (button.model.keyAction == YYIKeyActionCharacter || button.model.keyAction == YYIKeyActionSpace) {
        [self.delegate keyboardView:self confirmText:button.model.symbol];
    } else {
        [self.delegate keyboardView:self shouldDoAction:button.model.keyAction];
    }
}

#pragma mark - 算式候选
// 数字面板的按键不进引擎，光标前的算式算出的结果填进候选栏
- (void)inputTextDidChange:(NSString *)keyword {
    _expressionCandidates = [YYIRime expressionCandidatesForText:keyword];
    [self.delegate keyboardView:self candidateWords:_expressionCandidates pinyin:nil confirmingPinyin:nil underLineRange:NSMakeRange(0, 0)];
}

- (void)selectCandidateAt:(NSInteger)index {
    if (index >= _expressionCandidates.count) {
        return;
    }
    [self.delegate keyboardView:self confirmText:_expressionCandidates[index]];
}

#pragma mark - delegate
#pragma mark ---YYINineGridViewDelegate
- (__kindof UIView *)nineGridView:(YYINineGridView *)nineGridView itemAtIndex:(NSInteger)index {
    if (index >= _dataModel.inputs.count) {
        return nil;
    }

    YYISymbolsModel *model = _dataModel.inputs[index];

    YYIKeyButton *button = [YYIKeyButton buttonWithType:UIButtonTypeCustom];
    button.model = model;
    [button.titleLabel setFont:[UIFont systemFontOfSize:20]];

    button.tag = index;
    [button addTarget:self action:@selector(handleKeyButtonClick:) forControlEvents:UIControlEventTouchUpInside];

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

    YYIKeyButton *button = [YYIKeyButton buttonWithType:UIButtonTypeCustom];
    button.model = model;
    [button.titleLabel setFont:[UIFont systemFontOfSize:20]];

    button.tag = index;
    [button addTarget:self action:@selector(handleKeyButtonClick:) forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (NSInteger)numberForDividedLayoutView:(YYIDividedLayoutView *)dividedLayoutView {
    if (dividedLayoutView == self.rightKeysView) {
        return _dataModel.rightKeys.count;
    } else if (dividedLayoutView == self.bottomKeysView) {
        return _dataModel.bottomKeys.count;
    }
    return 0;
}

#pragma mark ---YYIVerticalScrollViewDelegate
- (BOOL)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath {
    [[YYIKeyboardFeedbackManager share] play];
    return YES;
}
- (void)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView didSelectedAtIndex:(NSInteger)index {
    if (index >= _dataModel.punctuations.count) {
        return;
    }
    NSString *text = _dataModel.punctuations[index].symbol;
    [self.delegate keyboardView:self confirmText:text];
}

- (NSInteger)verticalScrollViewNumerOfItem:(YYIVerticalScrollView *)verticalScrollView {
    return _dataModel.punctuations.count;
}

- (NSString *)verticalScrollView:(YYIVerticalScrollView *)verticalScrollView textAtIndex:(NSInteger)index {
    YYISymbolsModel *model = _dataModel.punctuations[index];
    NSString *text = model.symbol;
    if (model.isFullWidth) {
        text = [@" " stringByAppendingString:text];
    }
    return text;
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
        _leftKeysView.delegate = self;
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
        _mainKeysView.delegate = self;
        _mainKeysView.fontSize = 20;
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

@end



