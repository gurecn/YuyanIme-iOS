//
//  YYIPreviewViews.h
//  YYIKeyboard
//

#import <UIKit/UIKit.h>
#import "YYISettingsUI.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, YYIChinesePreviewScenario) {
    YYIChinesePreviewScenarioShijian = 0,
    YYIChinesePreviewScenarioHell,
};

/// 动效预览基类：未播放时展示静止帧，播放中由 CADisplayLink 驱动循环；
/// 点击未播放的预览请求页面激活，播放中点击可跳阶段或重播。
@interface YYIAnimatedPreviewView : UIView <YYIPreviewControllable>

@property (nonatomic, readonly, getter=isPlaying) BOOL playing;
@property (nonatomic, copy, nullable) void (^onRequestActivate)(void);

- (void)play;
- (void)stop;
- (void)restart;
- (void)seekTo:(NSTimeInterval)ms;

// 以下由子类覆写
- (NSTimeInterval)previewCycleDurationMs;
- (NSTimeInterval)idleTimeMs;
- (CGFloat)previewHeight;
- (BOOL)shouldLoop;
- (BOOL)tapEnabled;
- (void)drawPreviewInContext:(CGContextRef)context size:(CGSize)size elapsed:(NSTimeInterval)elapsed;
/// 返回 YES 表示点击已被预览消费（例如跳阶段）；未消费则重播
- (BOOL)onPreviewClickAtPoint:(CGPoint)point elapsed:(NSTimeInterval)elapsed;

@end

/// 中文输入预览：拼音上屏 / 选候选 / 联想词 / 当前时间与日期快捷码
@interface YYIChineseInputPreviewView : YYIAnimatedPreviewView

@property (nonatomic, assign) BOOL traditional;
@property (nonatomic, assign) BOOL association;
@property (nonatomic, assign) BOOL associationDate;
@property (nonatomic, assign) BOOL cnEnInput;

- (void)showScenario:(YYIChinesePreviewScenario)scenario;

@end

/// 双拼预览：按键串、按键提示与 26 键位
@interface YYIDoublePinyinPreviewView : YYIAnimatedPreviewView

/// flypy / natural / abc / mspy / sogou / ziguang
@property (nonatomic, copy) NSString *schemaIdentifier;
@property (nonatomic, assign) BOOL showMnemonic;

@end

/// 英文输入预览：拼写模式（候选补全）/ 直输模式切换与候选上屏追加空格
@interface YYIEnglishInputPreviewView : YYIAnimatedPreviewView

@property (nonatomic, assign) BOOL completionEnabled;
@property (nonatomic, assign) BOOL spaceAuto;

@end

/// 表情输入预览：候选栏追加 Emoji
@interface YYIEmojiInputPreviewView : YYIAnimatedPreviewView

@property (nonatomic, assign) BOOL showEmoji;

@end

/// 候选词字号预览
@interface YYICandidatePreviewView : YYIAnimatedPreviewView

@property (nonatomic, assign) CGFloat candidateSizeDp;

@end

/// 输入辅助预览：滑动空格键移动光标与触发距离
@interface YYIInputAssistPreviewView : YYIAnimatedPreviewView

@property (nonatomic, assign) BOOL spaceSwipeEnabled;
@property (nonatomic, assign) NSInteger swipeSpeed;

@end

typedef NS_ENUM(NSInteger, YYIKeyPressPreviewScenario) {
    YYIKeyPressPreviewScenarioAll = 0,
    YYIKeyPressPreviewScenarioTap,
    YYIKeyPressPreviewScenarioLongPress,
};

/// 按键预览：短按气泡与长按字符选择弹窗
@interface YYIKeyPressPreviewView : YYIAnimatedPreviewView

@property (nonatomic, assign) BOOL balloonShow;
@property (nonatomic, assign) NSInteger longPressTimeout;

- (void)showScenario:(YYIKeyPressPreviewScenario)scenario;

@end

/// 乱序17布局预览：左侧拼音选择栏显隐
@interface YYILx17LayoutPreviewView : YYIAnimatedPreviewView

@property (nonatomic, assign) BOOL leftPrefix;

@end

NS_ASSUME_NONNULL_END
