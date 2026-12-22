//
//  YYISettingsUI.m
//  YYIKeyboard
//

#import "YYISettingsUI.h"
#import "UIColor+YYIColor.h"

static UIViewController *YYIViewControllerForView(UIView *view) {
    UIResponder *responder = view;
    while (responder) {
        if ([responder isKindOfClass:[UIViewController class]]) {
            return (UIViewController *)responder;
        }
        responder = responder.nextResponder;
    }
    UIWindow *keyWindow = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        for (UIWindow *window in windowScene.windows) {
            if (window.isKeyWindow) {
                keyWindow = window;
                break;
            }
        }
        if (keyWindow) {
            break;
        }
    }
    UIViewController *controller = keyWindow.rootViewController;
    while (controller.presentedViewController) {
        controller = controller.presentedViewController;
    }
    return controller;
}

#pragma mark - YYISettingsPageVC

@interface YYISettingsPageVC ()
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, strong) NSMutableArray<UIView<YYIPreviewControllable> *> *previews;
@property (nonatomic, assign) BOOL didBuildScrollView;
@end

@implementation YYISettingsPageVC

- (NSMutableArray<UIView<YYIPreviewControllable> *> *)previews {
    if (!_previews) {
        _previews = [NSMutableArray array];
    }
    return _previews;
}

- (void)loadView {
    // 部分设置页历史上带同名 xib，重写为卡片页后不能再自动加载
    self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor yyi_pageBackgroundColor];
    if (self.navigationController) {
        self.navigationController.navigationBar.barTintColor = [UIColor yyi_pageBackgroundColor];
    }
    [self buildScrollViewIfNeeded];
}

- (void)buildScrollViewIfNeeded {
    if (self.didBuildScrollView) {
        return;
    }
    self.didBuildScrollView = YES;

    UIScrollView *scrollView = [[UIScrollView alloc] init];
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    scrollView.backgroundColor = [UIColor clearColor];
    scrollView.alwaysBounceVertical = YES;
    scrollView.showsVerticalScrollIndicator = NO;
    scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:scrollView];
    self.scrollView = scrollView;

    UIStackView *contentStack = [[UIStackView alloc] init];
    contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.alignment = UIStackViewAlignmentFill;
    contentStack.spacing = 0;
    [scrollView addSubview:contentStack];
    self.contentStack = contentStack;

    [NSLayoutConstraint activateConstraints:@[
        [scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [contentStack.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor],
        [contentStack.leadingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.leadingAnchor],
        [contentStack.trailingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.trailingAnchor],
        [contentStack.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor],
        [contentStack.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor],
    ]];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopPreviews];
}

- (void)addSectionTitle:(NSString *)title {
    [self buildScrollViewIfNeeded];
    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = title;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor yyi_detailColor];
    label.numberOfLines = 1;

    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:28],
        [label.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-28],
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:18],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-8],
    ]];
    [self.contentStack addArrangedSubview:container];
}

- (UIStackView *)addCard {
    [self buildScrollViewIfNeeded];
    UIView *wrapper = [[UIView alloc] init];
    wrapper.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *cardView = [[UIView alloc] init];
    cardView.translatesAutoresizingMaskIntoConstraints = NO;
    cardView.backgroundColor = [UIColor yyi_cardBackgroundColor];
    cardView.layer.cornerRadius = 12;
    cardView.layer.masksToBounds = YES;
    [wrapper addSubview:cardView];

    UIStackView *rowStack = [[UIStackView alloc] init];
    rowStack.translatesAutoresizingMaskIntoConstraints = NO;
    rowStack.axis = UILayoutConstraintAxisVertical;
    rowStack.alignment = UIStackViewAlignmentFill;
    rowStack.spacing = 0;
    [cardView addSubview:rowStack];

    [NSLayoutConstraint activateConstraints:@[
        [cardView.topAnchor constraintEqualToAnchor:wrapper.topAnchor],
        [cardView.bottomAnchor constraintEqualToAnchor:wrapper.bottomAnchor],
        [cardView.leadingAnchor constraintEqualToAnchor:wrapper.leadingAnchor constant:12],
        [cardView.trailingAnchor constraintEqualToAnchor:wrapper.trailingAnchor constant:-12],
        [rowStack.topAnchor constraintEqualToAnchor:cardView.topAnchor],
        [rowStack.bottomAnchor constraintEqualToAnchor:cardView.bottomAnchor],
        [rowStack.leadingAnchor constraintEqualToAnchor:cardView.leadingAnchor],
        [rowStack.trailingAnchor constraintEqualToAnchor:cardView.trailingAnchor],
    ]];
    [self.contentStack addArrangedSubview:wrapper];
    return rowStack;
}

- (UIView *)dividerView {
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *line = [[UIView alloc] init];
    line.translatesAutoresizingMaskIntoConstraints = NO;
    line.backgroundColor = [UIColor yyi_separatorColor];
    [container addSubview:line];
    [NSLayoutConstraint activateConstraints:@[
        [line.heightAnchor constraintEqualToConstant:0.5],
        [line.topAnchor constraintEqualToAnchor:container.topAnchor],
        [line.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
        [line.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16],
        [line.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16],
    ]];
    return container;
}

- (void)addRow:(UIView *)row toCard:(UIStackView *)card {
    if (card.arrangedSubviews.count > 0) {
        [card addArrangedSubview:[self dividerView]];
    }
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [card addArrangedSubview:row];
}

- (void)addPreviewCardWithPreview:(UIView<YYIPreviewControllable> *)preview rows:(NSArray<UIView *> *)rows {
    UIStackView *card = [self addCard];

    UIView *previewWrapper = [[UIView alloc] init];
    previewWrapper.translatesAutoresizingMaskIntoConstraints = NO;
    preview.translatesAutoresizingMaskIntoConstraints = NO;
    [previewWrapper addSubview:preview];
    [NSLayoutConstraint activateConstraints:@[
        [preview.topAnchor constraintEqualToAnchor:previewWrapper.topAnchor constant:12],
        [preview.bottomAnchor constraintEqualToAnchor:previewWrapper.bottomAnchor constant:-12],
        [preview.leadingAnchor constraintEqualToAnchor:previewWrapper.leadingAnchor constant:12],
        [preview.trailingAnchor constraintEqualToAnchor:previewWrapper.trailingAnchor constant:-12],
    ]];
    [card addArrangedSubview:previewWrapper];

    [self.previews addObject:preview];
    __weak typeof(self) weakSelf = self;
    __weak typeof(preview) weakPreview = preview;
    preview.onRequestActivate = ^{
        [weakSelf activatePreview:weakPreview];
    };

    for (UIView *row in rows) {
        [self addRow:row toCard:card];
    }
}

- (void)addFootnote:(NSString *)text {
    [self buildScrollViewIfNeeded];
    NSMutableParagraphStyle *style = [[NSMutableParagraphStyle alloc] init];
    style.lineSpacing = 4;
    NSAttributedString *attributed = [[NSAttributedString alloc] initWithString:text attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12],
        NSForegroundColorAttributeName: [UIColor yyi_detailColor],
        NSParagraphStyleAttributeName: style,
    }];
    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.numberOfLines = 0;
    label.attributedText = attributed;

    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:28],
        [label.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-28],
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:10],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
    ]];
    [self.contentStack addArrangedSubview:container];
}

- (void)addCustomView:(UIView *)view {
    [self buildScrollViewIfNeeded];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentStack addArrangedSubview:view];
}

- (void)activatePreview:(nullable UIView<YYIPreviewControllable> *)preview {
    for (UIView<YYIPreviewControllable> *other in self.previews) {
        if (other == preview) {
            continue;
        }
        if (other.isPlaying) {
            [other stop];
        }
    }
    if (preview && !preview.isPlaying) {
        [preview play];
    }
}

- (void)stopPreviews {
    for (UIView<YYIPreviewControllable> *preview in self.previews) {
        if (preview.isPlaying) {
            [preview stop];
        }
    }
}

@end

#pragma mark - YYISwitchRowView

@interface YYISwitchRowView () <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UISwitch *switchView;
@property (nonatomic, assign) BOOL defaultOn;
@end

@implementation YYISwitchRowView

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                         isOn:(BOOL)isOn
                    defaultOn:(BOOL)defaultOn
                     onToggle:(nullable void (^)(BOOL isOn))onToggle
                      onReset:(nullable void (^)(void))onReset {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _rowEnabled = YES;
        _on = isOn;
        _defaultOn = defaultOn;
        _onToggle = [onToggle copy];
        _onReset = [onReset copy];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:16];
        _titleLabel.textColor = [UIColor yyi_textColor];
        _titleLabel.numberOfLines = 1;
        _titleLabel.text = title;

        UIStackView *titleStack = [[UIStackView alloc] init];
        titleStack.translatesAutoresizingMaskIntoConstraints = NO;
        titleStack.axis = UILayoutConstraintAxisVertical;
        titleStack.alignment = UIStackViewAlignmentFill;
        titleStack.spacing = 2;
        [titleStack addArrangedSubview:_titleLabel];
        if (subtitle.length > 0) {
            _subtitleLabel = [[UILabel alloc] init];
            _subtitleLabel.font = [UIFont systemFontOfSize:13];
            _subtitleLabel.textColor = [UIColor yyi_detailColor];
            _subtitleLabel.numberOfLines = 0;
            _subtitleLabel.text = subtitle;
            [titleStack addArrangedSubview:_subtitleLabel];
        }
        [self addSubview:titleStack];

        _switchView = [[UISwitch alloc] init];
        _switchView.translatesAutoresizingMaskIntoConstraints = NO;
        _switchView.on = isOn;
        _switchView.onTintColor = [UIColor yyi_accentColor];
        _switchView.backgroundColor = [UIColor yyi_trackOffColor];
        _switchView.layer.cornerRadius = 15.5;
        _switchView.userInteractionEnabled = NO;
        [_switchView addTarget:self action:@selector(switchValueChanged:) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_switchView];

        [_titleLabel setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
        [_titleLabel setContentCompressionResistancePriority:UILayoutPriorityDefaultHigh forAxis:UILayoutConstraintAxisHorizontal];

        NSLayoutConstraint *preferredHeight = [self.heightAnchor constraintEqualToConstant:56];
        preferredHeight.priority = UILayoutPriorityDefaultLow;
        [NSLayoutConstraint activateConstraints:@[
            preferredHeight,
            [titleStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
            [titleStack.trailingAnchor constraintEqualToAnchor:_switchView.leadingAnchor constant:-8],
            [titleStack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [titleStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.topAnchor constant:12],
            [titleStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-12],
            [_switchView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
            [_switchView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        ]];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
        tap.delegate = self;
        [self addGestureRecognizer:tap];

        UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        longPress.minimumPressDuration = 0.5;
        [self addGestureRecognizer:longPress];
    }
    return self;
}

- (void)setOn:(BOOL)on {
    _on = on;
    _switchView.on = on;
}

- (void)setRowEnabled:(BOOL)rowEnabled {
    _rowEnabled = rowEnabled;
    self.alpha = rowEnabled ? 1.0 : 0.45;
    self.userInteractionEnabled = rowEnabled;
}

- (void)switchValueChanged:(UISwitch *)sender {
    if (!self.rowEnabled) {
        sender.on = _on;
        return;
    }
    if (_on == sender.isOn) {
        return;
    }
    _on = sender.isOn;
    if (self.onToggle) {
        self.onToggle(_on);
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    return self.rowEnabled;
}

- (void)handleTap:(UITapGestureRecognizer *)recognizer {
    if (!self.rowEnabled || recognizer.state != UIGestureRecognizerStateEnded) {
        return;
    }
    BOOL next = !_on;
    [self setOn:next];
    if (self.onToggle) {
        self.onToggle(next);
    }
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)recognizer {
    if (recognizer.state != UIGestureRecognizerStateBegan || !self.rowEnabled) {
        return;
    }
    [self showResetAlert];
}

- (void)showResetAlert {
    UIViewController *host = YYIViewControllerForView(self);
    if (!host) {
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:self.titleLabel.text
                                                                   message:@"是否要将此设置重置为默认值？"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"重置" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        [strongSelf setOn:strongSelf.defaultOn];
        if (strongSelf.onReset) {
            strongSelf.onReset();
        }
    }]];
    [host presentViewController:alert animated:YES completion:nil];
}

@end

#pragma mark - YYISliderRowView

@interface YYISliderRowView ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UIButton *resetButton;
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, assign) NSInteger minimum;
@property (nonatomic, assign) NSInteger maximum;
@property (nonatomic, assign) NSInteger step;
@property (nonatomic, copy) NSString *unit;
@property (nonatomic, strong, nullable) NSNumber *defaultValue;
@property (nonatomic, assign) NSInteger committedValue;
@end

@implementation YYISliderRowView

- (instancetype)initWithTitle:(NSString *)title
                       minimum:(NSInteger)minimum
                       maximum:(NSInteger)maximum
                          step:(NSInteger)step
                          unit:(nullable NSString *)unit
                  defaultValue:(nullable NSNumber *)defaultValue
                    tickLabels:(nullable NSArray<NSString *> *)tickLabels
                         value:(NSInteger)value
                onPreviewStart:(nullable void (^)(void))onPreviewStart
                onPreviewValue:(nullable void (^)(NSInteger value))onPreviewValue
                      onCommit:(nullable void (^)(NSInteger value))onCommit
                       onReset:(nullable void (^)(void))onReset {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _rowEnabled = YES;
        _minimum = minimum;
        _maximum = maximum;
        _step = MAX(step, 1);
        _unit = [unit copy] ?: @"";
        _defaultValue = defaultValue;
        _onPreviewStart = [onPreviewStart copy];
        _onPreviewValue = [onPreviewValue copy];
        _onCommit = [onCommit copy];
        _onReset = [onReset copy];
        _value = [self snapValue:value];
        _committedValue = _value;

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:16];
        _titleLabel.textColor = [UIColor yyi_textColor];
        _titleLabel.numberOfLines = 1;
        _titleLabel.text = title;
        [_titleLabel setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

        _valueLabel = [[UILabel alloc] init];
        _valueLabel.font = [UIFont systemFontOfSize:14];
        _valueLabel.textColor = [UIColor yyi_detailColor];
        _valueLabel.numberOfLines = 1;
        _valueLabel.textAlignment = NSTextAlignmentRight;
        [_valueLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [_valueLabel setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

        _resetButton = [UIButton buttonWithType:UIButtonTypeSystem];
        _resetButton.translatesAutoresizingMaskIntoConstraints = NO;
        [_resetButton setTitle:@"重置" forState:UIControlStateNormal];
        _resetButton.titleLabel.font = [UIFont systemFontOfSize:12];
        [_resetButton setTitleColor:[UIColor yyi_accentColor] forState:UIControlStateNormal];
        [_resetButton addTarget:self action:@selector(resetTapped) forControlEvents:UIControlEventTouchUpInside];
        [_resetButton setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [_resetButton setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

        UIStackView *trailingStack = [[UIStackView alloc] initWithArrangedSubviews:@[_valueLabel, _resetButton]];
        trailingStack.axis = UILayoutConstraintAxisHorizontal;
        trailingStack.alignment = UIStackViewAlignmentCenter;
        trailingStack.spacing = 6;
        [trailingStack setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

        UIStackView *headerStack = [[UIStackView alloc] initWithArrangedSubviews:@[_titleLabel, trailingStack]];
        headerStack.axis = UILayoutConstraintAxisHorizontal;
        headerStack.alignment = UIStackViewAlignmentCenter;
        headerStack.spacing = 8;

        _slider = [[UISlider alloc] init];
        _slider.translatesAutoresizingMaskIntoConstraints = NO;
        _slider.minimumValue = (float)minimum;
        _slider.maximumValue = (float)maximum;
        _slider.value = (float)_value;
        _slider.continuous = YES;
        _slider.minimumTrackTintColor = [UIColor yyi_accentColor];
        _slider.maximumTrackTintColor = [UIColor yyi_trackColor];
        [_slider setThumbImage:[UIImage imageNamed:@"yyi_slider_thumb_white"] forState:UIControlStateNormal];
        [_slider addTarget:self action:@selector(sliderTouchDown) forControlEvents:UIControlEventTouchDown];
        [_slider addTarget:self action:@selector(sliderValueChanged) forControlEvents:UIControlEventValueChanged];
        [_slider addTarget:self action:@selector(sliderTouchUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];

        UIStackView *bodyStack = [[UIStackView alloc] init];
        bodyStack.translatesAutoresizingMaskIntoConstraints = NO;
        bodyStack.axis = UILayoutConstraintAxisVertical;
        bodyStack.alignment = UIStackViewAlignmentFill;
        bodyStack.spacing = 0;
        [bodyStack addArrangedSubview:headerStack];
        [bodyStack addArrangedSubview:_slider];
        [bodyStack setCustomSpacing:6 afterView:headerStack];
        [bodyStack setCustomSpacing:2 afterView:_slider];

        if (tickLabels.count > 0) {
            UIStackView *tickStack = [[UIStackView alloc] init];
            tickStack.axis = UILayoutConstraintAxisHorizontal;
            tickStack.alignment = UIStackViewAlignmentCenter;
            tickStack.distribution = UIStackViewDistributionFillEqually;
            tickStack.spacing = 0;
            for (NSString *tick in tickLabels) {
                UILabel *label = [[UILabel alloc] init];
                label.font = [UIFont systemFontOfSize:12];
                label.textColor = [UIColor yyi_detailColor];
                label.textAlignment = NSTextAlignmentCenter;
                label.text = tick;
                label.numberOfLines = 1;
                label.adjustsFontSizeToFitWidth = YES;
                label.minimumScaleFactor = 0.8;
                [tickStack addArrangedSubview:label];
            }
            [bodyStack addArrangedSubview:tickStack];
        }

        [self addSubview:bodyStack];
        [NSLayoutConstraint activateConstraints:@[
            [bodyStack.topAnchor constraintEqualToAnchor:self.topAnchor constant:12],
            [bodyStack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-10],
            [bodyStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
            [bodyStack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
            [self.heightAnchor constraintGreaterThanOrEqualToConstant:56],
        ]];
        [self updateValueDisplay];
    }
    return self;
}

- (NSInteger)snapValue:(NSInteger)raw {
    NSInteger clamped = MIN(MAX(raw, self.minimum), self.maximum);
    if (self.step > 1) {
        NSInteger steps = (NSInteger)llround((double)(clamped - self.minimum) / (double)self.step);
        clamped = self.minimum + steps * self.step;
        clamped = MIN(MAX(clamped, self.minimum), self.maximum);
    }
    return clamped;
}

- (void)setValue:(NSInteger)value {
    NSInteger snapped = [self snapValue:value];
    _value = snapped;
    _committedValue = snapped;
    _slider.value = (float)snapped;
    [self updateValueDisplay];
}

- (void)setRowEnabled:(BOOL)rowEnabled {
    _rowEnabled = rowEnabled;
    self.alpha = rowEnabled ? 1.0 : 0.45;
    self.userInteractionEnabled = rowEnabled;
}

- (void)updateValueDisplay {
    _valueLabel.text = [NSString stringWithFormat:@"%ld%@", (long)_value, _unit];
    BOOL showReset = (_defaultValue != nil && _value != _defaultValue.integerValue);
    _resetButton.hidden = !showReset;
}

- (void)sliderTouchDown {
    if (!self.rowEnabled) {
        return;
    }
    if (self.onPreviewStart) {
        self.onPreviewStart();
    }
}

- (void)sliderValueChanged {
    if (!self.rowEnabled) {
        return;
    }
    NSInteger snapped = [self snapValue:(NSInteger)lroundf(_slider.value)];
    _slider.value = (float)snapped;
    _value = snapped;
    [self updateValueDisplay];
    if (self.onPreviewValue) {
        self.onPreviewValue(snapped);
    }
}

- (void)sliderTouchUp {
    if (!self.rowEnabled) {
        return;
    }
    NSInteger snapped = [self snapValue:(NSInteger)lroundf(_slider.value)];
    _slider.value = (float)snapped;
    _value = snapped;
    [self updateValueDisplay];
    if (snapped != _committedValue) {
        _committedValue = snapped;
        if (self.onCommit) {
            self.onCommit(snapped);
        }
    }
}

- (void)resetTapped {
    if (!self.rowEnabled || _defaultValue == nil) {
        return;
    }
    NSInteger def = [self snapValue:_defaultValue.integerValue];
    _value = def;
    _committedValue = def;
    _slider.value = (float)def;
    [self updateValueDisplay];
    if (self.onReset) {
        self.onReset();
    }
}

@end

#pragma mark - YYIChipsRowView

@interface YYIChipView : UIControl
@property (nonatomic, strong) UILabel *textLabel;
@property (nonatomic, assign) BOOL selectedState;
@end

@implementation YYIChipView

- (instancetype)initWithTitle:(NSString *)title {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _textLabel = [[UILabel alloc] init];
        _textLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _textLabel.font = [UIFont systemFontOfSize:13];
        _textLabel.textAlignment = NSTextAlignmentCenter;
        _textLabel.numberOfLines = 1;
        _textLabel.userInteractionEnabled = NO;
        _textLabel.text = title;
        [self addSubview:_textLabel];
        [NSLayoutConstraint activateConstraints:@[
            [_textLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:4],
            [_textLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-4],
            [_textLabel.topAnchor constraintEqualToAnchor:self.topAnchor constant:8],
            [_textLabel.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-8],
        ]];
        [self updateStyle];
    }
    return self;
}

- (void)setSelectedState:(BOOL)selectedState {
    _selectedState = selectedState;
    [self updateStyle];
}

- (void)updateStyle {
    if (_selectedState) {
        self.backgroundColor = [UIColor yyi_accentColor];
        _textLabel.textColor = [UIColor whiteColor];
    } else {
        self.backgroundColor = [UIColor yyi_fieldBackgroundColor];
        _textLabel.textColor = [UIColor yyi_textColor];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = CGRectGetHeight(self.bounds) / 2.0;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.75 : 1.0;
}

@end

@interface YYIChipsRowView ()
@property (nonatomic, strong) NSArray<YYIChipView *> *chipViews;
@end

@implementation YYIChipsRowView

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                      options:(NSArray<NSString *> *)options
                selectedIndex:(NSInteger)selectedIndex
                     onChange:(nullable void (^)(NSInteger index))onChange {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _rowEnabled = YES;
        _selectedIndex = MIN(MAX(selectedIndex, 0), MAX((NSInteger)options.count - 1, 0));
        _onChange = [onChange copy];

        UILabel *titleLabel = [[UILabel alloc] init];
        titleLabel.font = [UIFont systemFontOfSize:16];
        titleLabel.textColor = [UIColor yyi_textColor];
        titleLabel.numberOfLines = 1;
        titleLabel.text = title;

        UIStackView *titleStack = [[UIStackView alloc] init];
        titleStack.axis = UILayoutConstraintAxisVertical;
        titleStack.alignment = UIStackViewAlignmentFill;
        titleStack.spacing = 2;
        [titleStack addArrangedSubview:titleLabel];
        if (subtitle.length > 0) {
            UILabel *subtitleLabel = [[UILabel alloc] init];
            subtitleLabel.font = [UIFont systemFontOfSize:13];
            subtitleLabel.textColor = [UIColor yyi_detailColor];
            subtitleLabel.numberOfLines = 0;
            subtitleLabel.text = subtitle;
            [titleStack addArrangedSubview:subtitleLabel];
        }

        NSMutableArray<YYIChipView *> *chips = [NSMutableArray arrayWithCapacity:options.count];
        UIStackView *chipStack = [[UIStackView alloc] init];
        chipStack.axis = UILayoutConstraintAxisHorizontal;
        chipStack.alignment = UIStackViewAlignmentFill;
        chipStack.distribution = UIStackViewDistributionFillEqually;
        chipStack.spacing = 5;
        for (NSInteger index = 0; index < (NSInteger)options.count; index++) {
            YYIChipView *chip = [[YYIChipView alloc] initWithTitle:options[index]];
            chip.translatesAutoresizingMaskIntoConstraints = NO;
            chip.tag = index;
            [chip addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];
            [chipStack addArrangedSubview:chip];
            [chips addObject:chip];
        }
        self.chipViews = chips;

        UIStackView *bodyStack = [[UIStackView alloc] init];
        bodyStack.translatesAutoresizingMaskIntoConstraints = NO;
        bodyStack.axis = UILayoutConstraintAxisVertical;
        bodyStack.alignment = UIStackViewAlignmentFill;
        bodyStack.spacing = 10;
        [bodyStack addArrangedSubview:titleStack];
        [bodyStack addArrangedSubview:chipStack];

        [self addSubview:bodyStack];
        [NSLayoutConstraint activateConstraints:@[
            [bodyStack.topAnchor constraintEqualToAnchor:self.topAnchor constant:12],
            [bodyStack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-12],
            [bodyStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
            [bodyStack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
        ]];
        [self updateChipStyles];
    }
    return self;
}

- (void)setSelectedIndex:(NSInteger)selectedIndex {
    if (_selectedIndex == selectedIndex) {
        return;
    }
    _selectedIndex = selectedIndex;
    [self updateChipStyles];
}

- (void)setRowEnabled:(BOOL)rowEnabled {
    _rowEnabled = rowEnabled;
    self.alpha = rowEnabled ? 1.0 : 0.45;
    self.userInteractionEnabled = rowEnabled;
}

- (void)updateChipStyles {
    for (NSInteger index = 0; index < (NSInteger)self.chipViews.count; index++) {
        self.chipViews[index].selectedState = (index == _selectedIndex);
    }
}

- (void)chipTapped:(YYIChipView *)sender {
    if (!self.rowEnabled) {
        return;
    }
    NSInteger index = sender.tag;
    if (index < 0 || index >= (NSInteger)self.chipViews.count || index == _selectedIndex) {
        return;
    }
    _selectedIndex = index;
    [self updateChipStyles];
    if (self.onChange) {
        self.onChange(index);
    }
}

@end

#pragma mark - YYINavRowView

@interface YYINavRowView ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UIImageView *chevronView;
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, strong, nullable) UIColor *customValueColor;
@end

@implementation YYINavRowView

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                        value:(nullable NSString *)value
                 showsChevron:(BOOL)showsChevron
                        onTap:(nullable void (^)(void))onTap {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _rowEnabled = YES;
        _titleText = [title copy];
        _showsChevron = showsChevron;
        _onTap = [onTap copy];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:16];
        _titleLabel.textColor = [UIColor yyi_textColor];
        _titleLabel.numberOfLines = 1;
        _titleLabel.text = title;
        [_titleLabel setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

        _subtitleLabel = [[UILabel alloc] init];
        _subtitleLabel.font = [UIFont systemFontOfSize:13];
        _subtitleLabel.textColor = [UIColor yyi_detailColor];
        _subtitleLabel.numberOfLines = 0;
        _subtitleLabel.text = subtitle;
        _subtitleLabel.hidden = (subtitle.length == 0);

        UIStackView *titleStack = [[UIStackView alloc] initWithArrangedSubviews:@[_titleLabel, _subtitleLabel]];
        titleStack.translatesAutoresizingMaskIntoConstraints = NO;
        titleStack.axis = UILayoutConstraintAxisVertical;
        titleStack.alignment = UIStackViewAlignmentFill;
        titleStack.spacing = 2;
        [self addSubview:titleStack];

        _valueLabel = [[UILabel alloc] init];
        _valueLabel.font = [UIFont systemFontOfSize:14];
        _valueLabel.textColor = [UIColor yyi_detailColor];
        _valueLabel.numberOfLines = 1;
        _valueLabel.textAlignment = NSTextAlignmentRight;
        _valueLabel.text = value;
        _valueLabel.hidden = (value.length == 0);
        [_valueLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [_valueLabel setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

        UIImage *chevronImage = [UIImage systemImageNamed:@"chevron.right"
                                        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightSemibold]];
        _chevronView = [[UIImageView alloc] initWithImage:chevronImage];
        _chevronView.translatesAutoresizingMaskIntoConstraints = NO;
        _chevronView.tintColor = [UIColor yyi_detailColor];
        _chevronView.contentMode = UIViewContentModeCenter;
        _chevronView.hidden = !showsChevron;

        UIStackView *rightStack = [[UIStackView alloc] initWithArrangedSubviews:@[_valueLabel, _chevronView]];
        rightStack.translatesAutoresizingMaskIntoConstraints = NO;
        rightStack.axis = UILayoutConstraintAxisHorizontal;
        rightStack.alignment = UIStackViewAlignmentCenter;
        rightStack.spacing = 4;
        [rightStack setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [rightStack setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [self addSubview:rightStack];

        NSLayoutConstraint *preferredHeight = [self.heightAnchor constraintEqualToConstant:56];
        preferredHeight.priority = UILayoutPriorityDefaultLow;
        [NSLayoutConstraint activateConstraints:@[
            preferredHeight,
            [titleStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
            [titleStack.trailingAnchor constraintEqualToAnchor:rightStack.leadingAnchor constant:-8],
            [titleStack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [titleStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.topAnchor constant:12],
            [titleStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-12],
            [rightStack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
            [rightStack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [rightStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.topAnchor constant:12],
            [rightStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-12],
            [_chevronView.widthAnchor constraintEqualToConstant:18],
            [_chevronView.heightAnchor constraintEqualToConstant:18],
        ]];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (NSString *)subtitle {
    return _subtitleLabel.text;
}

- (void)setSubtitle:(nullable NSString *)subtitle {
    _subtitleLabel.text = subtitle;
    _subtitleLabel.hidden = (subtitle.length == 0);
}

- (NSString *)value {
    return _valueLabel.text;
}

- (void)setValue:(nullable NSString *)value {
    _valueLabel.text = value;
    _valueLabel.hidden = (value.length == 0);
}

- (void)setShowsChevron:(BOOL)showsChevron {
    _showsChevron = showsChevron;
    _chevronView.hidden = !showsChevron;
}

- (UIColor *)valueColor {
    return self.customValueColor ?: [UIColor yyi_detailColor];
}

- (void)setValueColor:(nullable UIColor *)valueColor {
    self.customValueColor = valueColor;
    _valueLabel.textColor = valueColor ?: [UIColor yyi_detailColor];
}

- (void)setRowEnabled:(BOOL)rowEnabled {
    _rowEnabled = rowEnabled;
    self.alpha = rowEnabled ? 1.0 : 0.45;
    self.userInteractionEnabled = rowEnabled;
}

- (void)handleTap {
    if (!self.rowEnabled) {
        return;
    }
    if (self.onTap) {
        self.onTap();
    }
}

@end

#pragma mark - YYIAppHeaderView

@implementation YYIAppHeaderView

- (instancetype)initWithName:(NSString *)name version:(NSString *)version {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        UIImageView *logoView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"yyi_logo"]];
        logoView.translatesAutoresizingMaskIntoConstraints = NO;
        logoView.contentMode = UIViewContentModeScaleAspectFit;
        logoView.layer.cornerRadius = 18;
        logoView.layer.masksToBounds = YES;

        UILabel *nameLabel = [[UILabel alloc] init];
        nameLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightMedium];
        nameLabel.textColor = [UIColor yyi_textColor];
        nameLabel.textAlignment = NSTextAlignmentCenter;
        nameLabel.numberOfLines = 1;
        nameLabel.text = name;

        UILabel *versionLabel = [[UILabel alloc] init];
        versionLabel.font = [UIFont systemFontOfSize:13];
        versionLabel.textColor = [UIColor yyi_detailColor];
        versionLabel.textAlignment = NSTextAlignmentCenter;
        versionLabel.numberOfLines = 1;
        versionLabel.text = version;

        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[logoView, nameLabel, versionLabel]];
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        stack.axis = UILayoutConstraintAxisVertical;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.spacing = 0;
        [stack setCustomSpacing:8 afterView:logoView];
        [stack setCustomSpacing:4 afterView:nameLabel];
        [self addSubview:stack];

        [NSLayoutConstraint activateConstraints:@[
            [logoView.widthAnchor constraintEqualToConstant:76],
            [logoView.heightAnchor constraintEqualToConstant:76],
            [stack.topAnchor constraintEqualToAnchor:self.topAnchor constant:28],
            [stack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-6],
            [stack.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.leadingAnchor constant:16],
            [stack.trailingAnchor constraintLessThanOrEqualToAnchor:self.trailingAnchor constant:-16],
        ]];
    }
    return self;
}

@end
