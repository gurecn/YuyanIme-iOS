//
//  YYIInputView.m
//  Keyboard
//
//

#import "YYIInputView.h"
#import "YYIKeyboardView.h"
#import "YYIKeyButton.h"
#import "YYISymbolsModel.h"
#import "YYIInputPreviewView.h"
#import "YYICandidateWordsView.h"
#import "YYIKBSettingModel.h"
#import "YYIInputViewToolBar.h"
#import "YYIOperationViewController.h"
#import <AVFoundation/AVFoundation.h>
#import "YYIKeyboardContainer.h"
#import "YYIOperationContainerView.h"
#import "YYIStatusBarView.h"
#import "YYIBubbleView.h"
#import "YYIKeyboardLocalStorage.h"
#import "YYIInputView+Keyboard.h"
#import "YYIKeyboardViewController.h"

@interface YYIInputView ()<YYIOperationDelegate> {

    NSArray <YYISymbolsModel *> *_dataArray;

    UIInputViewController * __weak _inputVC;
}
/// 加载xib使用
@property (nonatomic, strong) UIView *mainContentView;

/// 状态栏
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *topConstraint;

/// 工具栏
@property (weak, nonatomic) IBOutlet YYIInputViewToolBar *toolBar;

/// 操作页面
@property (weak, nonatomic) IBOutlet YYIOperationContainerView *operationContainer;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *operationContainerTop;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *operationContainerHeight;

/// 键盘整体高度
@property (nonatomic, strong) NSLayoutConstraint *heightConstraint;

@end

CGFloat const kTopTipbarHeight = 26;
CGFloat const kToolBarHeight = 42;
CGFloat const kKeyboardHeight = 215;

@implementation YYIInputView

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
    _mainContentView.frame = self.bounds;
}

- (void)updateConstraints {
    [super updateConstraints];
    if (!self.heightConstraint.active) {
        [self addConstraint:self.heightConstraint];
        self.heightConstraint.active = YES;

    }
}

#pragma mark - Actions

- (void)initData {
    _mainContentView = [[[NSBundle mainBundle] loadNibNamed:NSStringFromClass([self class]) owner:self options:nil] objectAtIndex:0];

    self.backgroundColor = [[UIColor lightGrayColor] colorWithAlphaComponent:0.5];
    [self addSubview:_mainContentView];
    
    _operationContainer.hidden = YES;

}

- (__kindof YYIOperationViewController *)setupOperationViewControllerWithOperation:(YYIKeyboardOperation)operation {

    _toolBar.currentOpertion = operation;

    YYIOperationViewController *operationViewController = [YYIOperationViewController viewControllerWithOperation:operation];
    operationViewController.needsInputModeSwitchKey = self.needsInputModeSwitchKey;
    operationViewController.hostView = self;
    operationViewController.delegate = self;


    [_operationContainer.viewController removeFromParentViewController];
    _operationContainer.viewController = operationViewController;
    if (operationViewController != nil) {
        [self.inputVC addChildViewController:operationViewController];
    }

    [self updateOperationViewLayout:operationViewController];


    return operationViewController;

}

- (void)updateOperationViewLayout:(YYIOperationViewController *)operationViewController {
    if (operationViewController.topOffset < 0) {
        _operationContainerTop.constant = 0;
        self.heightConstraint.constant = kKeyboardHeight + kTopTipbarHeight + kToolBarHeight - operationViewController.topOffset;
        _topConstraint.constant = -operationViewController.topOffset;
    } else {
        _operationContainerTop.constant = operationViewController.topOffset;
        self.heightConstraint.constant = kKeyboardHeight + kTopTipbarHeight + kToolBarHeight;
        _topConstraint.constant = 0;
    }

    self.heightConstraint.constant = MAX(_heightConstraint.constant, _operationContainerTop.constant + operationViewController.contentHeight);

    if (operationViewController.contentHeight == 0) {
        _operationContainerHeight.constant = _heightConstraint.constant - _operationContainerTop.constant;
    } else {
        _operationContainerHeight.constant = operationViewController.contentHeight;
    }
    [self layoutIfNeeded];

}

- (void)refreshOperationLayout {
    if (self.operationViewController) {
        [self updateOperationViewLayout:self.operationViewController];
    }
}

- (void)reloadAssociateWord:(NSString *)keyword {
    if (self.operationViewController && CGRectIntersectsRect(self.operationViewController.view.frame, _keyboardViewContainer.frame)) {
        return;
    }
    [self.keyboardView inputTextDidChange:keyword];
}

#pragma mark ---YYIOperationDelegate
- (void)operationView:(YYIOperationViewController *)operationView shouldDoAction:(YYIKeyboardOperation)action {
    if (self.shouldDoAction) {
        self.shouldDoAction(action);
    }
}

- (void)operationView:(YYIOperationViewController *)operationView confirmText:(NSString *)confirmText {
    if (self.keyButtonClick) {
        self.keyButtonClick(confirmText, YYIKeyActionCharacter);
    }
}

#pragma mark - setter && getter
- (YYIKeyboardView *)keyboardView {
    return _keyboardViewContainer.keyboardView;
}

- (YYIOperationViewController *)operationViewController {
    if ([_operationContainer.viewController isKindOfClass:[YYIOperationViewController class]]) {
        return (YYIOperationViewController *)_operationContainer.viewController;
    }
    return nil;
}

- (void)setShouldDoAction:(void (^)(YYIKeyboardOperation))shouldDoAction {
    _shouldDoAction = [shouldDoAction copy];
    __weak typeof(self)wSelf = self;
    _toolBar.shouldDoAction = ^(YYIKeyboardOperation action) {
        __strong typeof(wSelf)self = wSelf;
        if (self.shouldDoAction) {
            self.shouldDoAction(action);
        }
    };
}

- (void)setInputVC:(UIInputViewController *)inputViewController {
    self.translatesAutoresizingMaskIntoConstraints = NO;
    _inputVC = inputViewController;
    [inputViewController.view addSubview:self];
    [self.leftAnchor constraintEqualToAnchor:inputViewController.view.leftAnchor].active = YES;
    [self.bottomAnchor constraintEqualToAnchor:inputViewController.view.bottomAnchor].active = YES;
    [self.topAnchor constraintEqualToAnchor:inputViewController.view.topAnchor].active = YES;
    [self.rightAnchor constraintEqualToAnchor:inputViewController.view.rightAnchor].active = YES;

}

- (void)setNeedsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey {
    _needsInputModeSwitchKey = needsInputModeSwitchKey;
    _keyboardViewContainer.keyboardView.needsInputModeSwitchKey = _needsInputModeSwitchKey;
    _operationContainer.viewController.needsInputModeSwitchKey = _needsInputModeSwitchKey;
}

- (void)setKeyButtonClick:(void (^)(NSString *, YYIKeyAction))keyButtonClick {
    _keyButtonClick = ^(NSString *text, YYIKeyAction action) {
        if (keyButtonClick) {
            keyButtonClick(text, action);
        }
    };
}

- (NSLayoutConstraint *)heightConstraint {
    if (!_heightConstraint) {
        _heightConstraint = [NSLayoutConstraint constraintWithItem:self attribute:NSLayoutAttributeHeight relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:0.0 constant:kKeyboardHeight + kTopTipbarHeight + kToolBarHeight];
        _heightConstraint.priority = UILayoutPriorityRequired - 1;
    }
    return _heightConstraint;
}

@end
