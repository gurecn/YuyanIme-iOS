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
#import "YYIKeyboardSettingViewController.h"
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

@interface YYIOneHandedButton : UIButton
+ (instancetype)buttonWithImageName:(NSString *)imageName;
- (void)setImageName:(NSString *)imageName;
@end

@implementation YYIOneHandedButton

+ (instancetype)buttonWithImageName:(NSString *)imageName {
    YYIOneHandedButton *button = [[self alloc] initWithFrame:CGRectZero];
    button.imageView.contentMode = UIViewContentModeScaleAspectFit;
    button.tintColor = [UIColor yyi_textColor];
    [button setImageName:imageName];
    return button;
}

- (void)setImageName:(NSString *)imageName {
    UIImage *image = [[UIImage imageNamed:imageName] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [self setImage:image forState:UIControlStateNormal];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (!self.imageView) {
        return;
    }
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    CGFloat side = MAX(0, MIN(width, height) - 5);
    self.imageView.frame = CGRectMake((width - side) / 2.0, (height - side) / 2.0, side, side);
}

@end

@interface YYIOneHandedControlsView : UIView
@property (nonatomic, assign, getter=isExpanded) BOOL expanded;
@property (nonatomic, copy) void (^expandHandler)(void);
@property (nonatomic, copy) void (^switchSideHandler)(void);
@property (nonatomic, copy) void (^adjustHandler)(void);
@property (nonatomic, copy) void (^exitHandler)(void);
- (void)setRightHanded:(BOOL)rightHanded;
@end

@implementation YYIOneHandedControlsView {
    YYIOneHandedButton *_dotsButton;
    YYIOneHandedButton *_switchButton;
    YYIOneHandedButton *_adjustButton;
    YYIOneHandedButton *_exitButton;
    BOOL _rightHanded;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _dotsButton = [YYIOneHandedButton buttonWithImageName:@"ic_one_handed_dots"];
        _switchButton = [YYIOneHandedButton buttonWithImageName:@"ic_menu_one_hand_right"];
        _adjustButton = [YYIOneHandedButton buttonWithImageName:@"ic_menu_height"];
        _exitButton = [YYIOneHandedButton buttonWithImageName:@"ic_menu_keyboard"];
        [_dotsButton addTarget:self action:@selector(handleExpand) forControlEvents:UIControlEventTouchUpInside];
        [_switchButton addTarget:self action:@selector(handleSwitchSide) forControlEvents:UIControlEventTouchUpInside];
        [_adjustButton addTarget:self action:@selector(handleAdjust) forControlEvents:UIControlEventTouchUpInside];
        [_exitButton addTarget:self action:@selector(handleExit) forControlEvents:UIControlEventTouchUpInside];
        for (UIButton *button in @[_dotsButton, _switchButton, _adjustButton, _exitButton]) {
            [self addSubview:button];
        }
        [self updateVisibility];
    }
    return self;
}

- (void)setExpanded:(BOOL)expanded {
    _expanded = expanded;
    [self updateVisibility];
    [self setNeedsLayout];
}

- (void)updateVisibility {
    _dotsButton.hidden = _expanded;
    _switchButton.hidden = !_expanded;
    _adjustButton.hidden = !_expanded;
    _exitButton.hidden = !_expanded;
}

- (void)setRightHanded:(BOOL)rightHanded {
    if (_rightHanded == rightHanded) {
        return;
    }
    _rightHanded = rightHanded;
    [_switchButton setImageName:rightHanded ? @"ic_menu_one_hand" : @"ic_menu_one_hand_right"];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            UIColor *tintColor = [UIColor yyi_textColor];
            for (UIButton *button in @[_dotsButton, _switchButton, _adjustButton, _exitButton]) {
                button.tintColor = tintColor;
            }
        }
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    if (!_expanded) {
        _dotsButton.frame = CGRectMake(0, 0, width, height);
        return;
    }
    CGFloat itemHeight = height / 3.0;
    _switchButton.frame = CGRectMake(0, 0, width, itemHeight);
    _adjustButton.frame = CGRectMake(0, itemHeight, width, itemHeight);
    _exitButton.frame = CGRectMake(0, itemHeight * 2, width, height - itemHeight * 2);
}

- (void)handleExpand {
    if (self.expandHandler) {
        self.expandHandler();
    }
}

- (void)handleSwitchSide {
    if (self.switchSideHandler) {
        self.switchSideHandler();
    }
}

- (void)handleAdjust {
    if (self.adjustHandler) {
        self.adjustHandler();
    }
}

- (void)handleExit {
    if (self.exitHandler) {
        self.exitHandler();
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
    BOOL _oneHandedExpanded;
}
/// 加载xib使用
@property (nonatomic, strong) UIView *mainContentView;

/// 键盘调整遮罩
@property (nonatomic, strong) YYIKeyboardAdjustOverlayView *adjustOverlay;
/// 键盘调整模式顶部标题栏
@property (nonatomic, strong) UIView *adjustHeaderView;
/// 单手模式空白侧悬浮控件
@property (nonatomic, strong) YYIOneHandedControlsView *oneHandedControlsView;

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
NSString *const YYIKeyboardKeyTouchBeganNotification = @"YYIKeyboardKeyTouchBeganNotification";

static const CGFloat kKeyboardMinHeight = 150;
static const CGFloat kKeyboardMaxHeight = 320;
static const CGFloat kKeyboardMinWidth = 300;
static const CGFloat kKeyboardMinWidthRatio = 0.65;
static const CGFloat kOneHandedMinWidth = 200;
static const CGFloat kOneHandedMinWidthRatio = 0.5;
static const CGFloat kOneHandedButtonSize = 40;
static const CGFloat kOneHandedButtonEdge = 4;
static const CGFloat kOneHandedDefaultWidthRatio = 0.8;
static const CGFloat kOneHandedDefaultOffsetXRatio = 1;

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
        _oneHandedExpanded = NO;
        self.oneHandedControlsView.hidden = YES;
        return;
    }
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    BOOL oneHanded = storage.isOneHandedEnabled;
    CGFloat widthRatio = [self clampedWidthRatio:oneHanded ? storage.oneHandedWidthRatio : storage.keyboardWidthRatio];
    CGFloat offsetRatio = [self clampedOffsetXRatio:oneHanded ? storage.oneHandedOffsetXRatio : storage.keyboardOffsetXRatio];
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
    [self.candidateWordsView setButtonContainerAtStart:(oneHanded && offsetRatio < 0)];
    [self layoutOneHandedControlsWithAvailableWidth:availableWidth originX:originX contentWidth:contentWidth originY:originY];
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

    [self setupOneHandedControls];
    
    _operationContainer.hidden = YES;

    __weak typeof(self) weakSelf = self;
    _toolBar.menuBarDidChange = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self reloadMenuCustomState];
    };
}

- (void)setupOneHandedControls {
    YYIOneHandedControlsView *controls = [[YYIOneHandedControlsView alloc] initWithFrame:CGRectZero];
    controls.hidden = YES;
    __weak typeof(self) weakSelf = self;
    controls.expandHandler = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self->_oneHandedExpanded = YES;
        [self refreshOneHandedControls];
    };
    controls.switchSideHandler = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self switchOneHandedSide];
    };
    controls.adjustHandler = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self->_oneHandedExpanded = NO;
        [self refreshOneHandedControls];
        if (self.operationViewController) {
            [self setupOperationViewControllerWithOperation:YYIKeyboardOperationRemove];
        }
        [self enterKeyboardAdjustMode];
    };
    controls.exitHandler = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self setOneHandedEnabled:NO];
    };
    self.oneHandedControlsView = controls;
    [self addSubview:controls];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleKeyboardKeyTouchBegan:) name:YYIKeyboardKeyTouchBeganNotification object:nil];
}

- (void)handleKeyboardKeyTouchBegan:(NSNotification *)notification {
    [self collapseOneHandedControls];
}

- (void)refreshOneHandedControls {
    [self setNeedsLayout];
    [self layoutIfNeeded];
}

- (void)layoutOneHandedControlsWithAvailableWidth:(CGFloat)availableWidth originX:(CGFloat)originX contentWidth:(CGFloat)contentWidth originY:(CGFloat)originY {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    if (!storage.isOneHandedEnabled || self.adjustOverlay) {
        _oneHandedExpanded = NO;
        self.oneHandedControlsView.hidden = YES;
        return;
    }
    BOOL rightHanded = [self clampedOffsetXRatio:storage.oneHandedOffsetXRatio] > 0;
    CGFloat blankLeft = rightHanded ? 0 : originX + contentWidth;
    CGFloat blankWidth = rightHanded ? originX : availableWidth - blankLeft;
    if (blankWidth < kOneHandedButtonSize + kOneHandedButtonEdge * 2) {
        _oneHandedExpanded = NO;
        self.oneHandedControlsView.hidden = YES;
        return;
    }
    CGFloat keyTop = originY + kTopTipbarHeight + kToolBarHeight;
    CGFloat keyHeight = MAX(0, [self currentKeyboardHeight]);
    CGFloat x = blankLeft + (blankWidth - kOneHandedButtonSize) / 2.0;
    CGFloat y = _oneHandedExpanded ? keyTop : keyTop + (keyHeight - kOneHandedButtonSize) / 2.0;
    CGFloat height = _oneHandedExpanded ? keyHeight : kOneHandedButtonSize;
    self.oneHandedControlsView.expanded = _oneHandedExpanded;
    [self.oneHandedControlsView setRightHanded:rightHanded];
    self.oneHandedControlsView.frame = CGRectMake(x, y, kOneHandedButtonSize, height);
    self.oneHandedControlsView.hidden = NO;
    [self.oneHandedControlsView setNeedsLayout];
}

- (void)setOneHandedEnabled:(BOOL)enabled {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    storage.oneHandedEnabled = enabled;
    _oneHandedExpanded = enabled;
    if (self.adjustOverlay) {
        [self exitKeyboardAdjustMode];
    }
    [self syncKeyboardGeometryLayout];
    [self refreshOneHandedControls];
    [_toolBar refreshMenuItemsState];
}

- (void)setToolBarMenuEditMode:(BOOL)editMode {
    _toolBar.menuEditMode = editMode;
}

- (void)reloadMenuCustomState {
    [_toolBar reloadMenuItems];
    if ([self.operationViewController isKindOfClass:[YYIKeyboardSettingViewController class]]) {
        [(YYIKeyboardSettingViewController *)self.operationViewController reloadMenuState];
    }
}

- (void)collapseOneHandedControls {
    if (!_oneHandedExpanded) {
        return;
    }
    _oneHandedExpanded = NO;
    [self refreshOneHandedControls];
}

- (void)switchOneHandedSide {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    _oneHandedExpanded = NO;
    CGFloat currentOffset = [self clampedOffsetXRatio:storage.oneHandedOffsetXRatio];
    CGFloat targetOffset = currentOffset > 0 ? -1.0 : 1.0;
    [self applyKeyboardGeometryWithHeight:[self currentKeyboardHeight] widthRatio:storage.oneHandedWidthRatio offsetRatio:targetOffset];
    [storage saveGeometry];
    [self refreshOneHandedControls];
}

- (__kindof YYIOperationViewController *)setupOperationViewControllerWithOperation:(YYIKeyboardOperation)operation {

    [self exitKeyboardAdjustMode];

    _toolBar.menuEditMode = NO;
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
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    CGFloat height = storage.isOneHandedEnabled ? storage.oneHandedKeyboardHeight : storage.keyboardHeight;
    return [self clampedKeyboardHeight:height];
}

- (CGFloat)clampedKeyboardHeight:(CGFloat)height {
    return MIN(MAX(height, kKeyboardMinHeight), kKeyboardMaxHeight);
}

- (CGFloat)clampedWidthRatio:(CGFloat)ratio {
    CGFloat availableWidth = CGRectGetWidth(self.bounds);
    BOOL oneHanded = [YYIKeyboardLocalStorage share].isOneHandedEnabled;
    CGFloat minWidth = oneHanded ? kOneHandedMinWidth : kKeyboardMinWidth;
    CGFloat minWidthRatio = oneHanded ? kOneHandedMinWidthRatio : kKeyboardMinWidthRatio;
    CGFloat minRatio = minWidthRatio;
    if (availableWidth > 0) {
        minRatio = MIN(1.0, MAX(minWidth, availableWidth * minWidthRatio) / availableWidth);
    }
    return MIN(MAX(ratio, minRatio), 1.0);
}

- (CGFloat)clampedOffsetXRatio:(CGFloat)ratio {
    return MIN(MAX(ratio, -1.0), 1.0);
}

- (void)applyKeyboardGeometryWithHeight:(CGFloat)height widthRatio:(CGFloat)widthRatio offsetRatio:(CGFloat)offsetRatio {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    CGFloat clampedHeight = [self clampedKeyboardHeight:height];
    CGFloat clampedWidthRatio = [self clampedWidthRatio:widthRatio];
    CGFloat clampedOffsetRatio = [self clampedOffsetXRatio:offsetRatio];
    if (storage.isOneHandedEnabled) {
        storage.oneHandedKeyboardHeight = clampedHeight;
        storage.oneHandedWidthRatio = clampedWidthRatio;
        storage.oneHandedOffsetXRatio = clampedOffsetRatio;
    } else {
        storage.keyboardHeight = clampedHeight;
        storage.keyboardWidthRatio = clampedWidthRatio;
        storage.keyboardOffsetXRatio = clampedOffsetRatio;
    }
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
    _oneHandedExpanded = NO;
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
    BOOL oneHanded = storage.isOneHandedEnabled;
    _dragStartHeight = [self currentKeyboardHeight];
    _dragStartWidthRatio = [self clampedWidthRatio:oneHanded ? storage.oneHandedWidthRatio : storage.keyboardWidthRatio];
    _dragStartOffsetRatio = [self clampedOffsetXRatio:oneHanded ? storage.oneHandedOffsetXRatio : storage.keyboardOffsetXRatio];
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
    if (storage.isOneHandedEnabled) {
        storage.oneHandedKeyboardHeight = kKeyboardHeight;
        storage.oneHandedWidthRatio = kOneHandedDefaultWidthRatio;
        storage.oneHandedOffsetXRatio = kOneHandedDefaultOffsetXRatio;
    } else {
        storage.keyboardHeight = kKeyboardHeight;
        storage.keyboardWidthRatio = 1;
        storage.keyboardOffsetXRatio = 0;
    }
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
