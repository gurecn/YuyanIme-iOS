//
//  YYIInputViewToolBar.m
//  Keyboard
//
//

#import "YYIInputViewToolBar.h"
#import "YYIKeyboardLocalStorage.h"
#import "YYIKeyboardSettingModel.h"
#import "YYILocalStorageManager.h"
#import "UIColor+YYIColor.h"
#import "UIColor+YYIColorStandard.h"

static const CGFloat kMenuBarItemSize = 34;
static const CGFloat kMenuBarItemSlot = 40;
static const CGFloat kMenuEditBackWidth = 36;
static const CGFloat kMenuBarIconSize = 32;
static const CGFloat kMenuBarItemIconInset = 3;

static UIColor *YYIMenuBarItemBackgroundColor(void) {
    return [UIColor yyi_colorWithLightHexString:@"#FFFFFF" darkHexString:@"#46464A"];
}

static UIImage *YYIMenuBarIconImage(NSString *name) {
    static NSMutableDictionary<NSString *, UIImage *> *cache;
    if (!cache) {
        cache = [NSMutableDictionary dictionary];
    }
    UIImage *cached = cache[name];
    if (cached) {
        return cached;
    }
    UIImage *image = [UIImage imageNamed:name];
    if (!image) {
        return nil;
    }
    CGSize size = CGSizeMake(kMenuBarIconSize, kMenuBarIconSize);
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size];
    UIImage *scaled = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
    }];
    scaled = [scaled imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    cache[name] = scaled;
    return scaled;
}

@interface YYIMenuBarButton : UIButton
@property (nonatomic, copy) NSString *menuID;
@property (nonatomic, strong) UIImageView *badgeView;
@end

@implementation YYIMenuBarButton
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.imageView.contentMode = UIViewContentModeScaleAspectFit;
        _badgeView = [[UIImageView alloc] init];
        _badgeView.contentMode = UIViewContentModeScaleAspectFit;
        _badgeView.userInteractionEnabled = NO;
        [self addSubview:_badgeView];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.imageView.image) {
        self.imageView.frame = CGRectInset(self.bounds, kMenuBarItemIconInset, kMenuBarItemIconInset);
    }
    CGFloat badgeSize = 14;
    self.badgeView.frame = CGRectMake(CGRectGetWidth(self.bounds) - badgeSize - 1, 1, badgeSize, badgeSize);
}
@end

@interface YYIInputViewToolBar ()
@property (nonatomic, strong) CAShapeLayer *bottomLineLayer;
@property (weak, nonatomic) IBOutlet UIButton *settingButton;
@property (weak, nonatomic) IBOutlet UIButton *emojiButton;
@property (weak, nonatomic) IBOutlet UIButton *hideButton;
@property (weak, nonatomic) IBOutlet UIView *separatorView;

@property (nonatomic, strong) UIScrollView *menuScrollView;
@property (nonatomic, strong) UIView *menuContentView;
@property (nonatomic, strong) UIButton *editBackButton;
@property (nonatomic, strong) UILabel *editTitleLabel;
@property (nonatomic, copy) NSArray<NSString *> *menuItems;
@property (nonatomic, copy) NSArray<YYIMenuBarButton *> *menuButtons;
@property (nonatomic, assign) NSInteger draggingIndex;
@end

@implementation YYIInputViewToolBar
- (void)setupUI {
    [super setupUI];
    [self.layer addSublayer:self.bottomLineLayer];
    _separatorView.backgroundColor = [UIColor yyi_dividingLineColor];

    // xib 里的表情按钮保留作右侧约束锚点，工具栏项全部改由 menuScrollView 动态渲染
    _emojiButton.hidden = YES;
    _emojiButton.userInteractionEnabled = NO;

    self.menuScrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.menuScrollView.showsHorizontalScrollIndicator = NO;
    self.menuScrollView.showsVerticalScrollIndicator = NO;
    self.menuScrollView.delaysContentTouches = NO;
    self.menuScrollView.directionalLockEnabled = YES;
    [self addSubview:self.menuScrollView];

    self.menuContentView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.menuScrollView addSubview:self.menuContentView];

    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleMenuItemLongPress:)];
    longPress.minimumPressDuration = 0.3;
    [self.menuContentView addGestureRecognizer:longPress];

    self.editBackButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.editBackButton.tintColor = [UIColor yyi_textColor];
    self.editBackButton.hidden = YES;
    [self.editBackButton addTarget:self action:@selector(handleMenuEditBack) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.editBackButton];

    self.editTitleLabel = [[UILabel alloc] init];
    self.editTitleLabel.text = @"定制工具栏";
    self.editTitleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    self.editTitleLabel.textColor = [UIColor yyi_textColor];
    self.editTitleLabel.hidden = YES;
    [self addSubview:self.editTitleLabel];

    [self updateColors];
    [self reloadMenuItems];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self updateColors];
        }
    }
}

- (void)updateColors {
    _separatorView.backgroundColor = [UIColor yyi_dividingLineColor];
    _bottomLineLayer.strokeColor = [UIColor yyi_dividingLineColor].CGColor;
    self.editBackButton.tintColor = [UIColor yyi_textColor];
    self.editTitleLabel.textColor = [UIColor yyi_textColor];
    [self updateSettingButtonImage];
    [self updateRightButton];
    [self updateMenuItemStates];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    // 嵌套 xib 的子视图（settingButton / separatorView 等）约束要到 mainContentView 本次布局才生效，
    // 不先布局会读到 xib 原始 745pt 宽度下的旧 frame，菜单按钮被排到可视区外
    [self.mainContentView layoutIfNeeded];
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(0, CGRectGetHeight(self.bounds))];
    [path addLineToPoint:CGPointMake(CGRectGetMidX(_settingButton.frame) - 4, CGRectGetHeight(self.bounds))];
    [path addLineToPoint:CGPointMake(CGRectGetMidX(_settingButton.frame), CGRectGetHeight(self.bounds) - 4)];
    [path addLineToPoint:CGPointMake(CGRectGetMidX(_settingButton.frame) + 4, CGRectGetHeight(self.bounds))];
    [path addLineToPoint:CGPointMake(CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds))];
    self.bottomLineLayer.path = path.CGPath;

    [self layoutMenuBarContent];
}

- (void)layoutMenuBarContent {
    CGFloat height = CGRectGetHeight(self.bounds);
    if (height <= 0) {
        return;
    }
    CGRect separatorRect = [self convertRect:_separatorView.frame fromView:_separatorView.superview];
    CGFloat rightEdge = CGRectGetMinX(separatorRect) - 5;
    CGFloat leftEdge = CGRectGetMaxX(_settingButton.frame);
    if (self.isMenuEditMode) {
        self.editBackButton.frame = CGRectMake(2, 0, kMenuEditBackWidth, height);
        [self.editTitleLabel sizeToFit];
        CGSize titleSize = self.editTitleLabel.bounds.size;
        CGFloat titleX = kMenuEditBackWidth;
        self.editTitleLabel.frame = CGRectMake(titleX, (height - titleSize.height) / 2.0, titleSize.width, titleSize.height);
        leftEdge = titleX + titleSize.width + 4;
    }
    CGFloat availableWidth = MAX(0, rightEdge - leftEdge);
    self.menuScrollView.frame = CGRectMake(leftEdge, 0, availableWidth, height);

    NSUInteger count = self.menuButtons.count;
    CGFloat itemsWidth = count * kMenuBarItemSlot;
    CGFloat contentWidth = MAX(availableWidth, itemsWidth);
    self.menuContentView.frame = CGRectMake(0, 0, contentWidth, height);
    self.menuScrollView.contentSize = CGSizeMake(contentWidth, height);
    self.menuScrollView.scrollEnabled = itemsWidth > availableWidth && self.draggingIndex < 0;

    CGFloat startX = MAX(0, availableWidth - itemsWidth);
    CGFloat itemY = (height - kMenuBarItemSize) / 2.0;
    for (NSUInteger i = 0; i < count; i++) {
        YYIMenuBarButton *button = self.menuButtons[i];
        button.frame = CGRectMake(startX + i * kMenuBarItemSlot + (kMenuBarItemSlot - kMenuBarItemSize) / 2.0, itemY, kMenuBarItemSize, kMenuBarItemSize);
    }
}

- (IBAction)showSetting {
    if (self.shouldDoAction) {
        self.shouldDoAction(YYIKeyboardOperationSetting);
    }
    [self layoutSubviews];
}

- (IBAction)showEmoji {
    if (self.shouldDoAction) {
        self.shouldDoAction(YYIKeyboardOperationEmoji);
    }
}

- (IBAction)dismissKeyboard {
    if (self.isMenuEditMode) {
        if (self.shouldDoAction) {
            self.shouldDoAction(YYIKeyboardOperationMenuEditDone);
        }
        return;
    }
    if (self.shouldDoAction) {
        self.shouldDoAction(YYIKeyboardOperationDismissKeyboard);
    }
}

- (IBAction)handleLongTap:(UILongPressGestureRecognizer *)sender {
    if (self.isMenuEditMode) {
        return;
    }
    if (sender.state == UIGestureRecognizerStateBegan) {
        [self dismissKeyboard];
    }
}

- (void)handleMenuEditBack {
    if (self.shouldDoAction) {
        self.shouldDoAction(YYIKeyboardOperationMenuEditDone);
    }
}

#pragma mark - 工具栏项目

- (void)reloadMenuItems {
    self.menuItems = [[YYIKeyboardLocalStorage share] menuBarItems];
    for (UIView *subview in [self.menuContentView.subviews copy]) {
        [subview removeFromSuperview];
    }
    self.draggingIndex = -1;
    NSMutableArray<YYIMenuBarButton *> *buttons = [NSMutableArray array];
    for (NSString *menuID in self.menuItems) {
        YYIKeyboardSettingModel *model = [YYIKeyboardSettingModel modelWithMenuID:menuID];
        YYIMenuBarButton *button = [[YYIMenuBarButton alloc] initWithFrame:CGRectZero];
        button.menuID = menuID;
        button.backgroundColor = YYIMenuBarItemBackgroundColor();
        button.layer.cornerRadius = kMenuBarItemSize / 2.0;
        UIImage *image = [[UIImage imageNamed:model.imageName] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        [button setImage:image forState:UIControlStateNormal];
        if (self.isMenuEditMode) {
            button.badgeView.image = [[UIImage imageNamed:@"ic_menu_minus"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            button.badgeView.tintColor = [UIColor blue_1];
            button.badgeView.hidden = NO;
        } else {
            button.badgeView.hidden = YES;
        }
        [button addTarget:self action:@selector(handleMenuButtonTap:) forControlEvents:UIControlEventTouchUpInside];
        [self.menuContentView addSubview:button];
        [buttons addObject:button];
    }
    self.menuButtons = [buttons copy];
    [self updateMenuItemStates];
    [self setNeedsLayout];
    [self layoutIfNeeded];
}

- (void)refreshMenuItemsState {
    [self updateMenuItemStates];
}

- (void)updateMenuItemStates {
    BOOL hasFullAccess = [YYILocalStorageManager share].hasFullAccess;
    for (YYIMenuBarButton *button in self.menuButtons) {
        BOOL selected = [self isMenuSelected:button.menuID];
        YYIKeyboardOperation operation = [YYIKeyboardSettingModel modelWithMenuID:button.menuID].operation;
        BOOL accessDisabled = (operation == YYIKeyboardOperationShortcutPhrase || operation == YYIKeyboardOperationClipboard) && !hasFullAccess;
        button.backgroundColor = YYIMenuBarItemBackgroundColor();
        if (accessDisabled) {
            button.tintColor = [UIColor yyi_colorWithLightHexString:@"#C7C7CC" darkHexString:@"#5A5A5E"];
        } else {
            button.tintColor = selected ? [UIColor blue_1] : [UIColor yyi_colorWithLightHexString:@"#5D5D5D" darkHexString:@"#A7A7AD"];
        }
        button.badgeView.hidden = !self.isMenuEditMode;
    }
}

- (BOOL)isMenuSelected:(NSString *)menuID {
    YYIKeyboardOperation operation = [YYIKeyboardSettingModel modelWithMenuID:menuID].operation;
    if (operation == YYIKeyboardOperationOneHanded) {
        return [YYIKeyboardLocalStorage share].isOneHandedEnabled;
    }
    if (operation == YYIKeyboardOperationUnknown
        || operation == YYIKeyboardOperationCustom
        || operation == YYIKeyboardOperationShowMoreSetting
        || operation == YYIKeyboardOperationMenuEditDone) {
        return NO;
    }
    return operation == self.currentOpertion;
}

- (void)handleMenuButtonTap:(YYIMenuBarButton *)sender {
    if (self.isMenuEditMode) {
        [self removeBarMenuItem:sender.menuID];
        return;
    }
    YYIKeyboardSettingModel *model = [YYIKeyboardSettingModel modelWithMenuID:sender.menuID];
    if (model.operation == YYIKeyboardOperationUnknown) {
        return;
    }
    if (self.shouldDoAction) {
        self.shouldDoAction(model.operation);
    }
}

- (void)removeBarMenuItem:(NSString *)menuID {
    YYIKeyboardLocalStorage *storage = [YYIKeyboardLocalStorage share];
    NSMutableArray<NSString *> *bar = [[storage menuBarItems] mutableCopy];
    [bar removeObject:menuID];
    [storage saveMenuBar:bar];
    if (self.menuBarDidChange) {
        self.menuBarDidChange();
    } else {
        [self reloadMenuItems];
    }
}

#pragma mark - 长按拖拽排序

- (void)handleMenuItemLongPress:(UILongPressGestureRecognizer *)gesture {
    if (!self.isMenuEditMode) {
        return;
    }
    switch (gesture.state) {
        case UIGestureRecognizerStateBegan: {
            CGPoint point = [gesture locationInView:self.menuContentView];
            NSInteger index = [self menuItemIndexAtPoint:point];
            if (index < 0) {
                return;
            }
            self.draggingIndex = index;
            self.menuScrollView.scrollEnabled = NO;
            YYIMenuBarButton *button = self.menuButtons[index];
            button.alpha = 0.85;
            [self.menuContentView bringSubviewToFront:button];
            [self moveDraggedButtonToPoint:point];
            break;
        }
        case UIGestureRecognizerStateChanged: {
            if (self.draggingIndex < 0) {
                return;
            }
            CGPoint point = [gesture locationInView:self.menuContentView];
            NSInteger target = [self draggingTargetIndexAtPoint:point];
            if (target >= 0 && target != self.draggingIndex) {
                NSMutableArray<YYIMenuBarButton *> *buttons = [self.menuButtons mutableCopy];
                [buttons exchangeObjectAtIndex:self.draggingIndex withObjectAtIndex:target];
                self.menuButtons = [buttons copy];
                NSMutableArray<NSString *> *items = [self.menuItems mutableCopy];
                [items exchangeObjectAtIndex:self.draggingIndex withObjectAtIndex:target];
                self.menuItems = [items copy];
                self.draggingIndex = target;
                [self layoutMenuBarContent];
            }
            [self moveDraggedButtonToPoint:point];
            break;
        }
        default: {
            if (self.draggingIndex >= 0) {
                YYIMenuBarButton *button = self.menuButtons[self.draggingIndex];
                button.transform = CGAffineTransformIdentity;
                button.alpha = 1;
                self.draggingIndex = -1;
                self.menuScrollView.scrollEnabled = YES;
                [[YYIKeyboardLocalStorage share] saveMenuBar:self.menuItems];
                if (self.menuBarDidChange) {
                    self.menuBarDidChange();
                } else {
                    [self reloadMenuItems];
                }
            }
            break;
        }
    }
}

- (NSInteger)menuItemIndexAtPoint:(CGPoint)point {
    for (NSUInteger i = 0; i < self.menuButtons.count; i++) {
        CGRect frame = self.menuButtons[i].frame;
        if (CGRectContainsPoint(CGRectInset(frame, -2, 0), point)) {
            return (NSInteger)i;
        }
    }
    return -1;
}

- (NSInteger)draggingTargetIndexAtPoint:(CGPoint)point {
    NSUInteger count = self.menuButtons.count;
    if (count == 0) {
        return -1;
    }
    CGFloat availableWidth = CGRectGetWidth(self.menuScrollView.bounds);
    CGFloat startX = MAX(0, availableWidth - count * kMenuBarItemSlot);
    NSInteger index = (NSInteger)floor((point.x - startX) / kMenuBarItemSlot);
    return MIN(MAX(index, 0), (NSInteger)count - 1);
}

- (void)moveDraggedButtonToPoint:(CGPoint)point {
    if (self.draggingIndex < 0 || self.draggingIndex >= (NSInteger)self.menuButtons.count) {
        return;
    }
    NSUInteger count = self.menuButtons.count;
    CGFloat availableWidth = CGRectGetWidth(self.menuScrollView.bounds);
    CGFloat startX = MAX(0, availableWidth - count * kMenuBarItemSlot);
    CGFloat slotCenterX = startX + self.draggingIndex * kMenuBarItemSlot + kMenuBarItemSlot / 2.0;
    YYIMenuBarButton *button = self.menuButtons[self.draggingIndex];
    button.transform = CGAffineTransformMakeTranslation(point.x - slotCenterX, 0);
}

#pragma mark - setter && getter
- (void)setCurrentOpertion:(YYIKeyboardOperation)currentOpertion {
    _currentOpertion = currentOpertion;
 
    _settingButton.selected = currentOpertion == YYIKeyboardOperationSetting;
    [self updateSettingButtonImage];
    [self updateBottomLineVisibility];
    [self updateMenuItemStates];
}

- (void)setMenuEditMode:(BOOL)menuEditMode {
    if (_menuEditMode == menuEditMode) {
        return;
    }
    _menuEditMode = menuEditMode;
    _settingButton.hidden = menuEditMode;
    if (menuEditMode && !self.editBackButton.currentImage) {
        [self.editBackButton setImage:[[UIImage imageNamed:@"ic_menu_back"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
    }
    self.editBackButton.hidden = !menuEditMode;
    self.editTitleLabel.hidden = !menuEditMode;
    _emojiButton.hidden = YES;
    [self updateSettingButtonImage];
    [self updateRightButton];
    [self updateBottomLineVisibility];
    [self reloadMenuItems];
}

- (void)updateRightButton {
    if (self.isMenuEditMode) {
        [_hideButton setImage:YYIMenuBarIconImage(@"ic_menu_done") forState:UIControlStateNormal];
        _hideButton.tintColor = [UIColor blue_1];
    } else {
        [_hideButton setImage:YYIMenuBarIconImage(@"ic_menu_hide_keyboard") forState:UIControlStateNormal];
        _hideButton.tintColor = [UIColor yyi_textColor];
    }
}

- (void)updateBottomLineVisibility {
    _bottomLineLayer.hidden = self.currentOpertion != YYIKeyboardOperationSetting || self.isMenuEditMode;
}

- (void)updateSettingButtonImage {
    if (_settingButton.selected) {
        [_settingButton setImage:[[UIImage imageNamed:@"ic_menu_yuyan_active"] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal] forState:UIControlStateNormal];
    } else {
        [_settingButton setImage:[[UIImage imageNamed:@"ic_menu_yuyan_normal"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
        _settingButton.tintColor = [UIColor yyi_textColor];
    }
}

- (CAShapeLayer *)bottomLineLayer {
    if (!_bottomLineLayer) {
        _bottomLineLayer = [CAShapeLayer layer];
        _bottomLineLayer.lineWidth = 0.5;
        _bottomLineLayer.strokeColor = [UIColor yyi_dividingLineColor].CGColor;
        _bottomLineLayer.fillColor = [UIColor clearColor].CGColor;
        _bottomLineLayer.hidden = YES;
    }
    return _bottomLineLayer;
}

@end
