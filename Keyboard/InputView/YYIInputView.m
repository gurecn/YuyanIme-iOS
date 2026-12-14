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
#import "UIColor+YYIColor.h"

typedef NS_ENUM (NSInteger, YYIKeyboardAdjustDragType) {
    YYIKeyboardAdjustDragTypeNone = 0,
    YYIKeyboardAdjustDragTypeHeight,
    YYIKeyboardAdjustDragTypeWidthLeft,
    YYIKeyboardAdjustDragTypeWidthRight,
    YYIKeyboardAdjustDragTypeMove,
};

static UIColor *YYIKeyboardAdjustTintColor(void) {
    return [UIColor colorWithRed:191 / 255.0 green:191 / 255.0 blue:191 / 255.0 alpha:1];
}

static const CGFloat kAdjustHandleSize = 30;
static const CGFloat kAdjustHandleCenterInset = 25;
static const CGFloat kAdjustHandleHitInset = 14;

@interface YYIKeyboardAdjustButton : UIButton
+ (instancetype)buttonWithImageName:(NSString *)imageName title:(NSString *)title;
@end

@implementation YYIKeyboardAdjustButton

+ (instancetype)buttonWithImageName:(NSString *)imageName title:(NSString *)title {
    YYIKeyboardAdjustButton *button = [[self alloc] initWithFrame:CGRectZero];
    UIImage *image = [[UIImage imageNamed:imageName] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [button setImage:image forState:UIControlStateNormal];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:YYIKeyboardAdjustTintColor() forState:UIControlStateNormal];
    button.tintColor = YYIKeyboardAdjustTintColor();
    button.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    button.titleLabel.textAlignment = NSTextAlignmentCenter;
    button.imageView.contentMode = UIViewContentModeScaleAspectFit;
    return button;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    CGFloat iconSize = MIN(30, MAX(0, height - 16));
    self.imageView.frame = CGRectMake((width - iconSize) / 2, 0, iconSize, iconSize);
    self.titleLabel.frame = CGRectMake(0, iconSize + 2, width, height - iconSize - 2);
}

@end

@interface YYIKeyboardAdjustOverlayView : UIView <UIGestureRecognizerDelegate>

@property (nonatomic, copy) void (^panBegan)(YYIKeyboardAdjustDragType type);
@property (nonatomic, copy) void (^panChanged)(YYIKeyboardAdjustDragType type, CGFloat dx, CGFloat dy);
@property (nonatomic, copy) void (^panEnded)(void);
@property (nonatomic, copy) void (^resetHandler)(void);
@property (nonatomic, copy) void (^doneHandler)(void);

@end

@implementation YYIKeyboardAdjustOverlayView {
    UIImageView *_topHandle;
    UIImageView *_leftHandle;
    UIImageView *_rightHandle;
    UIImageView *_bottomHandle;
    YYIKeyboardAdjustButton *_resetButton;
    YYIKeyboardAdjustButton *_doneButton;
    YYIKeyboardAdjustDragType _dragType;
    CGPoint _dragStartPoint;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    self.backgroundColor = [UIColor colorWithRed:9 / 255.0 green:20 / 255.0 blue:36 / 255.0 alpha:0.8];

    _topHandle = [self handleWithImageName:@"ic_menu_menu" rotated:NO];
    _leftHandle = [self handleWithImageName:@"ic_menu_menu" rotated:YES];
    _rightHandle = [self handleWithImageName:@"ic_menu_menu" rotated:YES];
    _bottomHandle = [self handleWithImageName:@"ic_menu_move" rotated:NO];
    [self addSubview:_topHandle];
    [self addSubview:_leftHandle];
    [self addSubview:_rightHandle];
    [self addSubview:_bottomHandle];

    _resetButton = [YYIKeyboardAdjustButton buttonWithImageName:@"ic_menu_reset" title:@"重置"];
    [_resetButton addTarget:self action:@selector(handleReset) forControlEvents:UIControlEventTouchUpInside];
    _doneButton = [YYIKeyboardAdjustButton buttonWithImageName:@"ic_menu_done" title:@"确认"];
    [_doneButton addTarget:self action:@selector(handleDone) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_resetButton];
    [self addSubview:_doneButton];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    pan.delegate = self;
    pan.maximumNumberOfTouches = 1;
    [self addGestureRecognizer:pan];
}

- (UIImageView *)handleWithImageName:(NSString *)imageName rotated:(BOOL)rotated {
    UIImageView *handle = [[UIImageView alloc] initWithImage:[[UIImage imageNamed:imageName] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
    handle.tintColor = YYIKeyboardAdjustTintColor();
    handle.contentMode = UIViewContentModeScaleAspectFit;
    handle.bounds = CGRectMake(0, 0, kAdjustHandleSize, kAdjustHandleSize);
    if (rotated) {
        handle.transform = CGAffineTransformMakeRotation(M_PI_2);
    }
    return handle;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    _topHandle.center = CGPointMake(width / 2.0, kAdjustHandleCenterInset);
    _leftHandle.center = CGPointMake(kAdjustHandleCenterInset, height / 2.0);
    _rightHandle.center = CGPointMake(MAX(kAdjustHandleCenterInset, width - kAdjustHandleCenterInset), height / 2.0);
    _bottomHandle.center = CGPointMake(width / 2.0, MAX(kAdjustHandleCenterInset, height - kAdjustHandleCenterInset));

    static const CGFloat sideMargin = 50;
    static const CGFloat buttonHeight = 48;
    CGFloat innerLeft = MIN(sideMargin, width / 2);
    CGFloat halfWidth = MAX(0, (width - innerLeft * 2) / 2);
    CGFloat buttonY = MAX(0, (height - buttonHeight) / 2);
    _resetButton.frame = CGRectMake(innerLeft, buttonY, halfWidth, buttonHeight);
    _doneButton.frame = CGRectMake(innerLeft + halfWidth, buttonY, halfWidth, buttonHeight);
}

- (void)handleReset {
    if (self.resetHandler) {
        self.resetHandler();
    }
}

- (void)handleDone {
    if (self.doneHandler) {
        self.doneHandler();
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    for (UIView *view = touch.view; view && view != self; view = view.superview) {
        if ([view isKindOfClass:[UIControl class]]) {
            return NO;
        }
    }
    return YES;
}

- (YYIKeyboardAdjustDragType)dragTypeAtPoint:(CGPoint)point {
    if (CGRectContainsPoint(CGRectInset(_topHandle.frame, -kAdjustHandleHitInset, -kAdjustHandleHitInset), point)) {
        return YYIKeyboardAdjustDragTypeHeight;
    }
    if (CGRectContainsPoint(CGRectInset(_bottomHandle.frame, -kAdjustHandleHitInset, -kAdjustHandleHitInset), point)) {
        return YYIKeyboardAdjustDragTypeMove;
    }
    if (CGRectContainsPoint(CGRectInset(_leftHandle.frame, -kAdjustHandleHitInset, -kAdjustHandleHitInset), point)) {
        return YYIKeyboardAdjustDragTypeWidthLeft;
    }
    if (CGRectContainsPoint(CGRectInset(_rightHandle.frame, -kAdjustHandleHitInset, -kAdjustHandleHitInset), point)) {
        return YYIKeyboardAdjustDragTypeWidthRight;
    }
    return YYIKeyboardAdjustDragTypeNone;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) {
        _dragType = [self dragTypeAtPoint:[pan locationInView:self]];
        _dragStartPoint = [pan locationInView:self.window];
        if (self.panBegan) {
            self.panBegan(_dragType);
        }
    } else if (pan.state == UIGestureRecognizerStateChanged) {
        if (_dragType == YYIKeyboardAdjustDragTypeNone) {
            return;
        }
        CGPoint point = [pan locationInView:self.window];
        if (self.panChanged) {
            self.panChanged(_dragType, point.x - _dragStartPoint.x, point.y - _dragStartPoint.y);
        }
    } else {
        if (_dragType != YYIKeyboardAdjustDragTypeNone && self.panEnded) {
            self.panEnded();
        }
        _dragType = YYIKeyboardAdjustDragTypeNone;
    }
}

@end

@interface YYIInputView ()<YYIOperationDelegate> {

    NSArray <YYISymbolsModel *> *_dataArray;

    UIInputViewController * __weak _inputVC;

    CGFloat _dragStartHeight;
    CGFloat _dragStartWidthRatio;
    CGFloat _dragStartOffsetRatio;
    CGFloat _dragAvailableWidth;
    BOOL _collapsingAfterAdjust;
}
/// 加载xib使用
@property (nonatomic, strong) UIView *mainContentView;

/// 键盘调整遮罩
@property (nonatomic, strong) YYIKeyboardAdjustOverlayView *adjustOverlay;
/// 键盘调整模式顶部标题栏
@property (nonatomic, strong) UIView *adjustHeaderView;

/// 状态栏
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *topConstraint;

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

static const CGFloat kKeyboardMinHeight = 150;
static const CGFloat kKeyboardMaxHeight = 320;
static const CGFloat kKeyboardMinWidth = 300;
static const CGFloat kKeyboardMinWidthRatio = 0.65;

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
    CGFloat availableWidth = CGRectGetWidth(self.bounds);
    if (availableWidth <= 0) {
        _mainContentView.frame = self.bounds;
        return;
    }
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    CGFloat widthRatio = [self clampedWidthRatio:storage.keyboardWidthRatio];
    CGFloat offsetRatio = [self clampedOffsetXRatio:storage.keyboardOffsetXRatio];
    CGFloat contentWidth = availableWidth * widthRatio;
    CGFloat spareWidth = MAX(0, availableWidth - contentWidth);
    CGFloat originX = (availableWidth - contentWidth) / 2.0 + offsetRatio * spareWidth / 2.0;
    CGFloat rootHeight = CGRectGetHeight(self.bounds);
    CGFloat contentHeight = kTopTipbarHeight + kToolBarHeight + [self currentKeyboardHeight];
    CGFloat originY = 0;
    CGFloat contentViewHeight = rootHeight;
    if (self.adjustOverlay) {
        originY = MAX(0, rootHeight - contentHeight);
        contentViewHeight = contentHeight;
    } else if (_collapsingAfterAdjust) {
        if (rootHeight > contentHeight + 0.5) {
            originY = rootHeight - contentHeight;
            contentViewHeight = contentHeight;
        } else {
            _collapsingAfterAdjust = NO;
        }
    }
    _mainContentView.frame = CGRectMake(originX, originY, contentWidth, contentViewHeight);
    if (self.adjustHeaderView) {
        self.adjustHeaderView.frame = CGRectMake(0, kTopTipbarHeight, contentWidth, kToolBarHeight);
    }
    if (self.adjustOverlay) {
        CGFloat top = kTopTipbarHeight + kToolBarHeight;
        self.adjustOverlay.frame = CGRectMake(0, top, contentWidth, MAX(0, contentViewHeight - top));
    }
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

    self.backgroundColor = [UIColor clearColor];
    [self addSubview:_mainContentView];
    
    _operationContainer.hidden = YES;

}

- (__kindof YYIOperationViewController *)setupOperationViewControllerWithOperation:(YYIKeyboardOperation)operation {

    [self exitKeyboardAdjustMode];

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
    CGFloat height = [self currentKeyboardHeight] + kTopTipbarHeight + kToolBarHeight;
    if (operationViewController.topOffset < 0) {
        _operationContainerTop.constant = 0;
        _topConstraint.constant = -operationViewController.topOffset;
        height -= operationViewController.topOffset;
    } else {
        _operationContainerTop.constant = operationViewController.topOffset;
        _topConstraint.constant = 0;
    }

    self.heightConstraint.constant = MAX(height, _operationContainerTop.constant + operationViewController.contentHeight);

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

#pragma mark - geometry

- (CGFloat)currentKeyboardHeight {
    return [self clampedKeyboardHeight:[YYIKeyboardLocalStorage share].keyboardHeight];
}

- (CGFloat)clampedKeyboardHeight:(CGFloat)height {
    return MIN(MAX(height, kKeyboardMinHeight), kKeyboardMaxHeight);
}

- (CGFloat)clampedWidthRatio:(CGFloat)ratio {
    CGFloat availableWidth = CGRectGetWidth(self.bounds);
    CGFloat minRatio = kKeyboardMinWidthRatio;
    if (availableWidth > 0) {
        minRatio = MIN(1.0, MAX(kKeyboardMinWidth, availableWidth * kKeyboardMinWidthRatio) / availableWidth);
    }
    return MIN(MAX(ratio, minRatio), 1.0);
}

- (CGFloat)clampedOffsetXRatio:(CGFloat)ratio {
    return MIN(MAX(ratio, -1.0), 1.0);
}

- (void)applyKeyboardGeometryWithHeight:(CGFloat)height widthRatio:(CGFloat)widthRatio offsetRatio:(CGFloat)offsetRatio {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    storage.keyboardHeight = [self clampedKeyboardHeight:height];
    storage.keyboardWidthRatio = [self clampedWidthRatio:widthRatio];
    storage.keyboardOffsetXRatio = [self clampedOffsetXRatio:offsetRatio];
    [self syncKeyboardGeometryLayout];
}

- (void)layoutKeyboardImmediately {
    if (self.inputVC) {
        [self.inputVC.view setNeedsLayout];
        [self.inputVC.view layoutIfNeeded];
    }
    [self setNeedsLayout];
    [self layoutIfNeeded];
    [_mainContentView layoutIfNeeded];
}

- (void)syncKeyboardGeometryLayout {
    if (self.adjustOverlay) {
        [self setNeedsLayout];
        [self layoutIfNeeded];
        [_mainContentView layoutIfNeeded];
        return;
    }
    if (self.operationViewController) {
        [self updateOperationViewLayout:self.operationViewController];
    } else {
        self.heightConstraint.constant = [self currentKeyboardHeight] + kTopTipbarHeight + kToolBarHeight;
    }
    [self layoutKeyboardImmediately];
}

- (UIView *)adjustHeaderViewWithBackAction {
    UIView *header = [[UIView alloc] init];
    header.backgroundColor = [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#1C1C1E"];

    UIButton *backButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [backButton setImage:[[UIImage imageNamed:@"ic_menu_back"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
    backButton.tintColor = [UIColor yyi_textColor];
    backButton.translatesAutoresizingMaskIntoConstraints = NO;
    [backButton addTarget:self action:@selector(exitKeyboardAdjustMode) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:backButton];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"键盘调节";
    titleLabel.textColor = [UIColor yyi_textColor];
    titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:titleLabel];

    [NSLayoutConstraint activateConstraints:@[
        [backButton.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:10],
        [backButton.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [backButton.widthAnchor constraintEqualToConstant:40],
        [backButton.heightAnchor constraintEqualToConstant:40],
        [titleLabel.leadingAnchor constraintEqualToAnchor:backButton.trailingAnchor],
        [titleLabel.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
    ]];
    return header;
}

- (void)enterKeyboardAdjustMode {
    if (self.adjustOverlay) {
        return;
    }
    _collapsingAfterAdjust = NO;
    UIView *header = [self adjustHeaderViewWithBackAction];
    [self.mainContentView addSubview:header];
    self.adjustHeaderView = header;

    YYIKeyboardAdjustOverlayView *overlay = [[YYIKeyboardAdjustOverlayView alloc] initWithFrame:CGRectZero];
    __weak typeof(self) weakSelf = self;
    overlay.panBegan = ^(YYIKeyboardAdjustDragType type) {
        [weakSelf beginKeyboardAdjustDrag];
    };
    overlay.panChanged = ^(YYIKeyboardAdjustDragType type, CGFloat dx, CGFloat dy) {
        [weakSelf updateKeyboardAdjustDrag:type dx:dx dy:dy];
    };
    overlay.panEnded = ^{
        [[YYIKeyboardLocalStorage share] saveGeometry];
    };
    overlay.resetHandler = ^{
        [weakSelf resetKeyboardGeometry];
    };
    overlay.doneHandler = ^{
        [weakSelf exitKeyboardAdjustMode];
    };
    [self.mainContentView addSubview:overlay];
    self.adjustOverlay = overlay;

    self.heightConstraint.constant = kTopTipbarHeight + kToolBarHeight + kKeyboardMaxHeight;
    [self layoutKeyboardImmediately];
}

- (void)exitKeyboardAdjustMode {
    if (!self.adjustOverlay) {
        return;
    }
    [[YYIKeyboardLocalStorage share] saveGeometry];
    [self.adjustOverlay removeFromSuperview];
    self.adjustOverlay = nil;
    [self.adjustHeaderView removeFromSuperview];
    self.adjustHeaderView = nil;
    if (self.operationViewController) {
        [self updateOperationViewLayout:self.operationViewController];
        return;
    }
    _collapsingAfterAdjust = YES;
    self.heightConstraint.constant = kTopTipbarHeight + kToolBarHeight + [self currentKeyboardHeight];
    [self layoutKeyboardImmediately];
}

- (void)beginKeyboardAdjustDrag {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    _dragStartHeight = [self currentKeyboardHeight];
    _dragStartWidthRatio = [self clampedWidthRatio:storage.keyboardWidthRatio];
    _dragStartOffsetRatio = [self clampedOffsetXRatio:storage.keyboardOffsetXRatio];
    _dragAvailableWidth = MAX(CGRectGetWidth(self.bounds), 1);
}

- (void)updateKeyboardAdjustDrag:(YYIKeyboardAdjustDragType)type dx:(CGFloat)dx dy:(CGFloat)dy {
    CGFloat height = _dragStartHeight;
    CGFloat widthRatio = _dragStartWidthRatio;
    CGFloat offsetRatio = _dragStartOffsetRatio;
    switch (type) {
        case YYIKeyboardAdjustDragTypeHeight:
            height = _dragStartHeight - dy;
            break;
        case YYIKeyboardAdjustDragTypeWidthLeft:
        case YYIKeyboardAdjustDragTypeWidthRight: {
            CGFloat availableWidth = _dragAvailableWidth;
            CGFloat startSpare = MAX(0, availableWidth - availableWidth * _dragStartWidthRatio);
            CGFloat startLeft = startSpare / 2.0 * (1 + _dragStartOffsetRatio);
            CGFloat startRight = startSpare / 2.0 * (1 - _dragStartOffsetRatio);
            CGFloat minContentWidth = availableWidth * [self clampedWidthRatio:0];
            CGFloat left = startLeft;
            CGFloat right = startRight;
            if (type == YYIKeyboardAdjustDragTypeWidthLeft) {
                CGFloat maxLeft = MAX(0, availableWidth - startRight - minContentWidth);
                left = MIN(MAX(startLeft + dx, 0), maxLeft);
            } else {
                CGFloat maxRight = MAX(0, availableWidth - startLeft - minContentWidth);
                right = MIN(MAX(startRight - dx, 0), maxRight);
            }
            widthRatio = (availableWidth - left - right) / availableWidth;
            offsetRatio = (left + right) > 0 ? (left - right) / (left + right) : 0;
            break;
        }
        case YYIKeyboardAdjustDragTypeMove: {
            CGFloat contentWidth = _dragAvailableWidth * _dragStartWidthRatio;
            CGFloat maxOffset = (_dragAvailableWidth - contentWidth) / 2.0;
            if (maxOffset > 0) {
                offsetRatio = _dragStartOffsetRatio + dx / maxOffset;
            }
            break;
        }
        default:
            return;
    }
    [self applyKeyboardGeometryWithHeight:height widthRatio:widthRatio offsetRatio:offsetRatio];
}

- (void)resetKeyboardGeometry {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    storage.keyboardHeight = kKeyboardHeight;
    storage.keyboardWidthRatio = 1;
    storage.keyboardOffsetXRatio = 0;
    [storage saveGeometry];
    [self syncKeyboardGeometryLayout];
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
        _heightConstraint = [NSLayoutConstraint constraintWithItem:self attribute:NSLayoutAttributeHeight relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:0.0 constant:[self currentKeyboardHeight] + kTopTipbarHeight + kToolBarHeight];
        _heightConstraint.priority = UILayoutPriorityRequired - 1;
    }
    return _heightConstraint;
}

@end
