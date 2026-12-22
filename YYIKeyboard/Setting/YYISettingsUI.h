//
//  YYISettingsUI.h
//  YYIKeyboard
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// 动效预览统一契约：页面通过 activatePreview 互斥播放，预览自身负责静止帧与点击交互
@protocol YYIPreviewControllable <NSObject>
@property (nonatomic, readonly, getter=isPlaying) BOOL playing;
@property (nonatomic, copy, nullable) void (^onRequestActivate)(void);
- (void)play;
- (void)stop;
- (void)restart;
@end

/// 设置页基类：页面底色 + 滚动容器 + 分组标题 / 圆角卡片 / 分隔线 / 脚注 + 预览互斥
@interface YYISettingsPageVC : UIViewController

- (void)addSectionTitle:(NSString *)title;
/// 返回卡片内容容器，后续用 addRow:toCard: 按顺序追加行（自动插入分隔线）
- (UIStackView *)addCard;
- (void)addRow:(UIView *)row toCard:(UIStackView *)card;
/// 预览区与设置行共用同一张卡片：顶部 12 内边距预览，下方分隔线接各行
- (void)addPreviewCardWithPreview:(UIView<YYIPreviewControllable> *)preview
                             rows:(NSArray<UIView *> *)rows;
- (void)addFootnote:(NSString *)text;
- (void)addCustomView:(UIView *)view;

/// 同页预览互斥：先停止其他正在播放的预览，再播放目标预览（已在播放则不重启）
- (void)activatePreview:(nullable UIView<YYIPreviewControllable> *)preview;
- (void)stopPreviews;

@end

/// 开关行：整行可点切换，长按弹出重置确认，禁用态整行 45% 透明度且不响应交互
@interface YYISwitchRowView : UIView

@property (nonatomic, assign) BOOL on;
@property (nonatomic, assign) BOOL rowEnabled;
@property (nonatomic, copy, nullable) void (^onToggle)(BOOL isOn);
@property (nonatomic, copy, nullable) void (^onReset)(void);

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                         isOn:(BOOL)isOn
                    defaultOn:(BOOL)defaultOn
                     onToggle:(nullable void (^)(BOOL isOn))onToggle
                      onReset:(nullable void (^)(void))onReset;

@end

/// 滑杆行：拖动只预览、松手写偏好；当前值偏离默认值时显示「重置」
@interface YYISliderRowView : UIView

@property (nonatomic, assign) NSInteger value;
@property (nonatomic, assign) BOOL rowEnabled;
@property (nonatomic, copy, nullable) void (^onPreviewStart)(void);
@property (nonatomic, copy, nullable) void (^onPreviewValue)(NSInteger value);
@property (nonatomic, copy, nullable) void (^onCommit)(NSInteger value);
@property (nonatomic, copy, nullable) void (^onReset)(void);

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
                       onReset:(nullable void (^)(void))onReset;

@end

/// 等宽芯片单选行
@interface YYIChipsRowView : UIView

@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, assign) BOOL rowEnabled;
@property (nonatomic, copy, nullable) void (^onChange)(NSInteger index);

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                      options:(NSArray<NSString *> *)options
                selectedIndex:(NSInteger)selectedIndex
                     onChange:(nullable void (^)(NSInteger index))onChange;

@end

/// 跳转 / 取值行：标题 + 副标题 + 右侧值 + 箭头
@interface YYINavRowView : UIView

@property (nonatomic, copy, nullable) NSString *subtitle;
@property (nonatomic, copy, nullable) NSString *value;
@property (nonatomic, assign) BOOL showsChevron;
@property (nonatomic, assign) BOOL rowEnabled;
@property (nonatomic, strong, null_resettable) UIColor *valueColor;
@property (nonatomic, copy, nullable) void (^onTap)(void);

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                        value:(nullable NSString *)value
                 showsChevron:(BOOL)showsChevron
                        onTap:(nullable void (^)(void))onTap;

@end

/// 关于页顶部应用图标 + 名称 + 版本
@interface YYIAppHeaderView : UIView

- (instancetype)initWithName:(NSString *)name version:(NSString *)version;

@end

NS_ASSUME_NONNULL_END
