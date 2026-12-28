//
//  YYIPreviewViews.m
//  YYIKeyboard
//

#import "YYIPreviewViews.h"
#import "UIColor+YYIColor.h"
#import <math.h>

#pragma mark - Layout / drawing helpers

static UIColor *YYIColorForView(UIView *view, UIColor *color) {
    return [color resolvedColorWithTraitCollection:view.traitCollection];
}

static void YYIFillRoundedRect(CGContextRef ctx, CGRect rect, CGFloat radius, UIColor *color) {
    CGPathRef path = CGPathCreateWithRoundedRect(rect, radius, radius, NULL);
    CGContextAddPath(ctx, path);
    CGContextSetFillColorWithColor(ctx, color.CGColor);
    CGContextFillPath(ctx);
    CGPathRelease(path);
}

static void YYIFillRect(CGContextRef ctx, CGRect rect, UIColor *color) {
    CGContextSetFillColorWithColor(ctx, color.CGColor);
    CGContextFillRect(ctx, rect);
}

static void YYIFillCircle(CGContextRef ctx, CGPoint center, CGFloat radius, UIColor *color) {
    CGRect rect = CGRectMake(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0);
    CGContextSetFillColorWithColor(ctx, color.CGColor);
    CGContextFillEllipseInRect(ctx, rect);
}

static CGFloat YYITextWidth(NSString *text, UIFont *font) {
    if (text.length == 0) {
        return 0;
    }
    return [text sizeWithAttributes:@{NSFontAttributeName: font}].width;
}

static CGFloat YYIBaselineForCenter(UIFont *font, CGFloat centerY) {
    return centerY + (font.ascender + font.descender) / 2.0;
}

typedef NS_ENUM(NSInteger, YYITextAlignment) {
    YYITextAlignmentLeft = 0,
    YYITextAlignmentCenter,
    YYITextAlignmentRight,
};

/// x 为对齐锚点（同 Android Paint.Align）；超宽时按 maxWidth 横向压缩并保持锚点
static void YYIDrawText(CGContextRef ctx, NSString *text, CGFloat x, CGFloat baseline, YYITextAlignment alignment, UIFont *font, UIColor *color, CGFloat maxWidth) {
    if (text.length == 0) {
        return;
    }
    CGFloat measured = YYITextWidth(text, font);
    CGFloat scaleX = 1.0;
    CGFloat left;
    if (maxWidth > 0 && measured > maxWidth) {
        scaleX = maxWidth / measured;
        if (alignment == YYITextAlignmentCenter) {
            left = x - maxWidth / 2.0;
        } else if (alignment == YYITextAlignmentRight) {
            left = x - maxWidth;
        } else {
            left = x;
        }
    } else {
        if (alignment == YYITextAlignmentCenter) {
            left = x - measured / 2.0;
        } else if (alignment == YYITextAlignmentRight) {
            left = x - measured;
        } else {
            left = x;
        }
    }
    CGContextSaveGState(ctx);
    if (scaleX != 1.0) {
        CGContextTranslateCTM(ctx, left, 0);
        CGContextScaleCTM(ctx, scaleX, 1.0);
        CGContextTranslateCTM(ctx, -left, 0);
    }
    [text drawAtPoint:CGPointMake(left, baseline - font.ascender) withAttributes:@{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: color,
    }];
    CGContextRestoreGState(ctx);
}

static CGFloat YYIProgress(NSTimeInterval elapsed, NSTimeInterval start, NSTimeInterval duration) {
    if (duration <= 0) {
        return elapsed >= start ? 1.0 : 0.0;
    }
    return (CGFloat)MIN(MAX((elapsed - start) / duration, 0.0), 1.0);
}

static CGFloat YYIPingPong(CGFloat value) {
    CGFloat v = MIN(MAX(value, 0.0), 1.0);
    return v <= 0.5 ? v * 2.0 : (1.0 - v) * 2.0;
}

static CGFloat YYIProgressInOut(NSTimeInterval elapsed, NSTimeInterval start, NSTimeInterval end) {
    if (elapsed <= start || elapsed >= end) {
        return 0;
    }
    NSTimeInterval mid = (start + end) / 2.0;
    if (elapsed <= mid) {
        return (CGFloat)MIN(MAX((elapsed - start) / (mid - start), 0.0), 1.0);
    }
    return (CGFloat)MIN(MAX(1.0 - (elapsed - mid) / (end - mid), 0.0), 1.0);
}

static CGFloat YYIEaseInOut(CGFloat value) {
    CGFloat v = MIN(MAX(value, 0.0), 1.0);
    return v * v * (3.0 - 2.0 * v);
}

static CGFloat YYIEaseOutQuadratic(CGFloat value) {
    CGFloat inv = 1.0 - MIN(MAX(value, 0.0), 1.0);
    return 1.0 - inv * inv;
}

static CGFloat YYIEaseOutCubic(CGFloat value) {
    CGFloat inv = 1.0 - MIN(MAX(value, 0.0), 1.0);
    return 1.0 - inv * inv * inv;
}

static CGFloat YYILerp(CGFloat start, CGFloat end, CGFloat fraction) {
    return start + (end - start) * fraction;
}

static UIColor *YYIBlendColors(UIColor *from, UIColor *to, CGFloat ratio) {
    CGFloat fr = 0, fg = 0, fb = 0, fa = 0;
    CGFloat tr = 0, tg = 0, tb = 0, ta = 0;
    if (![from getRed:&fr green:&fg blue:&fb alpha:&fa] || ![to getRed:&tr green:&tg blue:&tb alpha:&ta]) {
        return to;
    }
    return [UIColor colorWithRed:fr * (1.0 - ratio) + tr * ratio
                           green:fg * (1.0 - ratio) + tg * ratio
                            blue:fb * (1.0 - ratio) + tb * ratio
                           alpha:1.0];
}

#pragma mark - Display link proxy

@class YYIAnimatedPreviewView;

@interface YYIAnimatedPreviewView (DisplayLinkTick)
- (void)handleDisplayLinkTick;
@end

@interface YYIDisplayLinkProxy : NSObject
@property (nonatomic, weak) YYIAnimatedPreviewView *view;
@end

@implementation YYIDisplayLinkProxy

- (void)tick:(CADisplayLink *)link {
    [self.view handleDisplayLinkTick];
}

@end

#pragma mark - YYIAnimatedPreviewView

@interface YYIAnimatedPreviewView ()
@property (nonatomic, readwrite, getter=isPlaying) BOOL playing;
@property (nonatomic, strong, nullable) CADisplayLink *displayLink;
@property (nonatomic, assign) NSTimeInterval elapsedMs;
@property (nonatomic, assign) NSTimeInterval animStart;
@property (nonatomic, assign) BOOL endedAtCycle;
@end

@implementation YYIAnimatedPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.contentMode = UIViewContentModeRedraw;
        self.userInteractionEnabled = YES;
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

#pragma mark Subclass hooks

- (NSTimeInterval)previewCycleDurationMs {
    return 4000.0;
}

- (NSTimeInterval)idleTimeMs {
    return 1000.0;
}

- (CGFloat)previewHeight {
    return 112.0;
}

- (BOOL)shouldLoop {
    return YES;
}

- (BOOL)tapEnabled {
    return YES;
}

- (void)drawPreviewInContext:(CGContextRef)context size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
}

- (BOOL)onPreviewClickAtPoint:(CGPoint)point elapsed:(NSTimeInterval)elapsed {
    return NO;
}

#pragma mark Intrinsic size

- (CGSize)intrinsicContentSize {
    return CGSizeMake(UIViewNoIntrinsicMetric, [self previewHeight]);
}

- (NSTimeInterval)cycleDurationMs {
    return MAX([self previewCycleDurationMs], 0.0);
}

- (NSTimeInterval)idleElapsedMs {
    NSTimeInterval cycle = [self cycleDurationMs];
    NSTimeInterval idle = [self idleTimeMs];
    return MIN(MAX(idle, 0.0), cycle);
}

- (NSTimeInterval)currentElapsedMs {
    NSTimeInterval elapsed = MAX((CACurrentMediaTime() - self.animStart) * 1000.0, 0.0);
    NSTimeInterval cycle = [self cycleDurationMs];
    if ([self shouldLoop]) {
        return cycle > 0.0 ? fmod(elapsed, cycle) : 0.0;
    }
    return MIN(elapsed, cycle);
}

#pragma mark Playback control

- (void)play {
    self.endedAtCycle = NO;
    self.playing = YES;
    self.elapsedMs = 0;
    self.animStart = CACurrentMediaTime();
    [self startDisplayLinkIfNeeded];
    [self setNeedsDisplay];
}

- (void)stop {
    self.playing = NO;
    self.endedAtCycle = NO;
    [self stopDisplayLink];
    self.elapsedMs = [self idleElapsedMs];
    [self setNeedsDisplay];
}

- (void)restart {
    if (self.playing) {
        self.endedAtCycle = NO;
        self.elapsedMs = 0;
        self.animStart = CACurrentMediaTime();
        [self startDisplayLinkIfNeeded];
    } else {
        [self stopDisplayLink];
        self.elapsedMs = [self idleElapsedMs];
    }
    [self setNeedsDisplay];
}

- (void)seekTo:(NSTimeInterval)ms {
    NSTimeInterval cycle = [self cycleDurationMs];
    NSTimeInterval target = MIN(MAX(ms, 0.0), cycle);
    self.elapsedMs = target;
    if (self.playing) {
        self.animStart = CACurrentMediaTime() - target / 1000.0;
        [self startDisplayLinkIfNeeded];
    }
    [self setNeedsDisplay];
}

#pragma mark Display link

- (void)startDisplayLinkIfNeeded {
    if (!self.playing || self.displayLink) {
        return;
    }
    if (self.window == nil || self.hidden || self.window.hidden) {
        return;
    }
    NSTimeInterval cycle = [self cycleDurationMs];
    if (cycle <= 0.0) {
        return;
    }
    if (![self shouldLoop] && self.elapsedMs >= cycle) {
        return;
    }
    self.animStart = CACurrentMediaTime() - self.elapsedMs / 1000.0;
    YYIDisplayLinkProxy *proxy = [[YYIDisplayLinkProxy alloc] init];
    proxy.view = self;
    CADisplayLink *link = [CADisplayLink displayLinkWithTarget:proxy selector:@selector(tick:)];
    [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    self.displayLink = link;
}

- (void)stopDisplayLink {
    [self.displayLink invalidate];
    self.displayLink = nil;
}

- (void)handleDisplayLinkTick {
    if (!self.playing || self.window == nil || self.hidden || self.window.hidden) {
        [self stopDisplayLink];
        return;
    }
    NSTimeInterval cycle = [self cycleDurationMs];
    if (cycle <= 0.0) {
        [self stopDisplayLink];
        return;
    }
    NSTimeInterval elapsed = MAX((CACurrentMediaTime() - self.animStart) * 1000.0, 0.0);
    if ([self shouldLoop]) {
        self.elapsedMs = fmod(elapsed, cycle);
    } else {
        self.elapsedMs = MIN(elapsed, cycle);
        if (elapsed >= cycle) {
            self.playing = NO;
            self.endedAtCycle = YES;
            [self stopDisplayLink];
        }
    }
    [self setNeedsDisplay];
}

#pragma mark Lifecycle

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window) {
        if (!self.playing) {
            self.elapsedMs = [self idleElapsedMs];
        } else {
            [self startDisplayLinkIfNeeded];
        }
        [self setNeedsDisplay];
    } else {
        self.playing = NO;
        self.endedAtCycle = NO;
        [self stopDisplayLink];
        [self setNeedsDisplay];
    }
}

- (void)setHidden:(BOOL)hidden {
    [super setHidden:hidden];
    if (hidden) {
        [self stopDisplayLink];
    } else {
        [self startDisplayLinkIfNeeded];
        [self setNeedsDisplay];
    }
}

- (void)traitCollectionDidChange:(nullable UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self setNeedsDisplay];
}

#pragma mark Drawing / interaction

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) {
        return;
    }
    CGSize size = self.bounds.size;
    if (size.width <= 0 || size.height <= 0) {
        return;
    }
    NSTimeInterval elapsed;
    if (self.playing) {
        elapsed = [self currentElapsedMs];
    } else if (self.endedAtCycle) {
        elapsed = [self cycleDurationMs];
    } else {
        elapsed = [self idleElapsedMs];
    }
    [self drawPreviewInContext:ctx size:size elapsed:elapsed];
}

- (void)handleTap:(UITapGestureRecognizer *)recognizer {
    if (![self tapEnabled] || recognizer.state != UIGestureRecognizerStateEnded) {
        return;
    }
    if (!self.playing) {
        if (self.onRequestActivate) {
            self.onRequestActivate();
        } else {
            [self play];
        }
        return;
    }
    NSTimeInterval elapsed = [self currentElapsedMs];
    if (![self onPreviewClickAtPoint:[recognizer locationInView:self] elapsed:elapsed]) {
        [self restart];
    }
}

@end

#pragma mark - YYIChineseInputPreviewView

@interface YYIChineseInputPreviewView ()
@property (nonatomic, assign) YYIChinesePreviewScenario scenario;
@end

@implementation YYIChineseInputPreviewView

static const NSTimeInterval kChineseTypingStart = 100.0;
static const NSTimeInterval kChineseCharInterval = 95.0;
static const NSTimeInterval kChineseCandidatesAt = 850.0;
static const NSTimeInterval kChineseSelectAt = 1200.0;
static const NSTimeInterval kChineseCommitAt = 1600.0;
static const NSTimeInterval kChineseAssocStagger = 100.0;
static const NSTimeInterval kChineseDateNoteAt = 2500.0;
static const NSTimeInterval kChineseCycle = 4600.0;

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _scenario = YYIChinesePreviewScenarioShijian;
        _traditional = NO;
        _association = YES;
        _associationDate = YES;
        _cnEnInput = NO;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)previewCycleDurationMs {
    return kChineseCycle;
}

- (NSTimeInterval)idleTimeMs {
    if (self.scenario == YYIChinesePreviewScenarioShijian && self.associationDate) {
        return kChineseSelectAt + 120.0;
    }
    if (self.association) {
        return kChineseCommitAt + 520.0;
    }
    return kChineseCommitAt + 260.0;
}

- (CGFloat)previewHeight {
    return 112.0;
}

- (void)showScenario:(YYIChinesePreviewScenario)scenario {
    if (self.scenario != scenario) {
        self.scenario = scenario;
        [self restart];
    }
}

- (void)setTraditional:(BOOL)traditional {
    if (_traditional != traditional) {
        _traditional = traditional;
        [self restart];
    }
}

- (void)setAssociation:(BOOL)association {
    if (_association != association) {
        _association = association;
        [self restart];
    }
}

- (void)setAssociationDate:(BOOL)associationDate {
    if (_associationDate != associationDate) {
        _associationDate = associationDate;
        [self restart];
    }
}

- (void)setCnEnInput:(BOOL)cnEnInput {
    if (_cnEnInput != cnEnInput) {
        _cnEnInput = cnEnInput;
        [self restart];
    }
}

- (NSString *)inputPinyin {
    return self.scenario == YYIChinesePreviewScenarioHell ? @"hell" : @"shijian";
}

- (NSInteger)splitIndex {
    return self.scenario == YYIChinesePreviewScenarioHell ? 2 : 3;
}

- (NSString *)composingText:(NSTimeInterval)elapsed {
    if (elapsed < kChineseTypingStart || elapsed >= kChineseCommitAt) {
        return @"";
    }
    NSString *full = [self inputPinyin];
    NSInteger typed = ((NSInteger)((elapsed - kChineseTypingStart) / kChineseCharInterval) + 1);
    typed = MIN(MAX(typed, 0), (NSInteger)full.length);
    return [self displayPinyin:typed];
}

- (NSString *)displayPinyin:(NSInteger)typed {
    if (typed <= 0) {
        return @"";
    }
    NSString *pinyin = [self inputPinyin];
    NSInteger split = [self splitIndex];
    if (typed <= split) {
        return [pinyin substringToIndex:MIN(typed, (NSInteger)pinyin.length)];
    }
    NSString *head = [pinyin substringToIndex:MIN(split, (NSInteger)pinyin.length)];
    NSString *tail = [pinyin substringWithRange:NSMakeRange(split, MIN(typed, (NSInteger)pinyin.length) - split)];
    return [NSString stringWithFormat:@"%@'%@", head, tail];
}

- (NSArray<NSString *> *)selectionCandidates {
    if (self.scenario == YYIChinesePreviewScenarioHell) {
        NSMutableArray<NSString *> *list = [NSMutableArray array];
        if (self.cnEnInput) {
            [list addObject:@"hell"];
        }
        [list addObject:@"合理了"];
        [list addObject:@"喝了"];
        [list addObject:(self.traditional ? @"和樂" : @"和乐")];
        return list;
    }
    NSArray<NSString *> *words = self.traditional
        ? @[@"時間", @"實踐", @"事件"]
        : @[@"时间", @"实践", @"事件"];
    if (self.associationDate) {
        return [words arrayByAddingObject:[self currentTimeText]];
    }
    return words;
}

- (NSString *)primaryWord {
    if (self.scenario == YYIChinesePreviewScenarioHell) {
        return @"合理了";
    }
    return self.traditional ? @"時間" : @"时间";
}

- (NSArray<NSString *> *)associationWords {
    if (self.scenario == YYIChinesePreviewScenarioHell) {
        return self.traditional ? @[@"嗎", @"啊", @"吧", @"呢"] : @[@"吗", @"啊", @"吧", @"呢"];
    }
    return self.traditional ? @[@"長", @"短", @"緊", @"段"] : @[@"长", @"短", @"紧", @"段"];
}

- (NSString *)currentTimeText {
    NSDateComponents *components = [[NSCalendar currentCalendar] components:(NSCalendarUnitHour | NSCalendarUnitMinute) fromDate:[NSDate date]];
    return [NSString stringWithFormat:@"%ld:%ld", (long)components.hour, (long)components.minute];
}

- (NSString *)currentDateText {
    NSDateComponents *components = [[NSCalendar currentCalendar] components:(NSCalendarUnitMonth | NSCalendarUnitDay) fromDate:[NSDate date]];
    return [NSString stringWithFormat:@"%ld月%ld日", (long)(components.month), (long)components.day];
}

- (NSString *)captionText:(NSTimeInterval)elapsed {
    if (elapsed < kChineseCandidatesAt) {
        return [NSString stringWithFormat:@"输入 %@", [self inputPinyin]];
    }
    if (elapsed < kChineseCommitAt) {
        return [NSString stringWithFormat:@"选择候选「%@」", [self primaryWord]];
    }
    if (self.scenario == YYIChinesePreviewScenarioShijian && self.associationDate && elapsed >= kChineseDateNoteAt) {
        return [NSString stringWithFormat:@"候选含当前时间 %@ · 日期快捷码 rq → %@", [self currentTimeText], [self currentDateText]];
    }
    if (!self.association) {
        return @"未开启中文联想，选择后候选栏为空";
    }
    return @"选择后显示联想词";
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *fieldColor = YYIColorForView(self, [UIColor yyi_fieldBackgroundColor]);
    UIColor *labelColor = YYIColorForView(self, [UIColor yyi_detailColor]);
    UIColor *barColor = YYIColorForView(self, [UIColor yyi_grayColor]);
    UIColor *textColor = YYIColorForView(self, [UIColor yyi_textColor]);

    CGFloat padding = 12.0;
    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, fieldColor);

    CGFloat composingTop = padding;
    CGFloat composingBottom = composingTop + 22.0;
    CGFloat barTop = composingBottom + 2.0;
    CGFloat barBottom = barTop + 42.0;
    YYIFillRoundedRect(ctx, CGRectMake(padding, barTop, width - padding * 2.0, barBottom - barTop), 8.0, barColor);

    UIFont *composingFont = [UIFont systemFontOfSize:13.0];
    NSString *composing = [self composingText:elapsed];
    CGFloat composingStart = padding + 10.0;
    CGFloat composingCenter = (composingTop + composingBottom) / 2.0;
    CGFloat composingBaseline = YYIBaselineForCenter(composingFont, composingCenter);
    YYIDrawText(ctx, composing, composingStart, composingBaseline, YYITextAlignmentLeft, composingFont, accent, 0);
    if (elapsed >= kChineseTypingStart && elapsed < kChineseCommitAt && ((NSInteger)(elapsed / 480.0)) % 2 == 0) {
        CGFloat cursorX = composingStart + YYITextWidth(composing, composingFont) + 2.0;
        CGFloat cursorHeight = 16.0;
        YYIFillRect(ctx, CGRectMake(cursorX, composingCenter - cursorHeight / 2.0, 1.6, cursorHeight), accent);
    }

    UIFont *candidateFont = [UIFont systemFontOfSize:17.0];
    UIFont *selectedFont = candidateFont;
    UIFont *tagFont = [UIFont boldSystemFontOfSize:10.0];
    CGFloat candidateCenter = (barTop + barBottom) / 2.0;
    CGFloat candidateBaseline = YYIBaselineForCenter(candidateFont, candidateCenter);

    NSString *tagText = (elapsed >= kChineseCommitAt && self.association) ? @"联想" : nil;
    CGFloat tagHorizontalPadding = 7.0;
    CGFloat tagHeight = 18.0;
    CGFloat tagWidth = tagText ? (YYITextWidth(tagText, tagFont) + tagHorizontalPadding * 2.0) : 0.0;
    CGFloat tagLeft = width - padding - 8.0 - tagWidth;
    CGFloat rightLimit = tagText ? (tagLeft - 8.0) : (width - padding - 8.0);

    CGFloat x = padding + 10.0;
    if (elapsed >= kChineseCandidatesAt && elapsed < kChineseCommitAt) {
        NSArray<NSString *> *candidates = [self selectionCandidates];
        NSInteger primaryIndex = 0;
        NSUInteger found = [candidates indexOfObject:[self primaryWord]];
        if (found != NSNotFound) {
            primaryIndex = (NSInteger)found;
        }
        NSInteger timeIndex = (self.scenario == YYIChinesePreviewScenarioShijian && self.associationDate)
            ? ((NSInteger)candidates.count - 1)
            : -1;
        CGFloat appear = YYIProgress(elapsed, kChineseCandidatesAt, 160.0);
        CGFloat selectProgress = YYIProgress(elapsed, kChineseSelectAt, 180.0);
        for (NSInteger index = 0; index < (NSInteger)candidates.count; index++) {
            NSString *word = candidates[index];
            BOOL selected = (index == primaryIndex && selectProgress > 0);
            CGFloat textWidth = YYITextWidth(word, selected ? selectedFont : candidateFont);
            if (x + textWidth > rightLimit && index > 0) {
                break;
            }
            if (selected) {
                UIColor *highlight = [accent colorWithAlphaComponent:selectProgress * 235.0 / 255.0];
                CGFloat padH = 8.0;
                CGRect highlightRect = CGRectMake(x - padH, barTop + 6.0, MIN(x + textWidth + padH, rightLimit + padH) - (x - padH), (barBottom - 6.0) - (barTop + 6.0));
                YYIFillRoundedRect(ctx, highlightRect, 6.0, highlight);
                YYIDrawText(ctx, word, x, candidateBaseline, YYITextAlignmentLeft, selectedFont, [UIColor whiteColor], 0);
            } else {
                UIColor *color = (index == timeIndex) ? accent : textColor;
                CGFloat alpha = (index == primaryIndex) ? 1.0 : appear;
                YYIDrawText(ctx, word, x, candidateBaseline, YYITextAlignmentLeft, candidateFont, [color colorWithAlphaComponent:alpha], 0);
            }
            x += textWidth + 14.0;
        }
    } else if (elapsed >= kChineseCommitAt && self.association) {
        NSArray<NSString *> *words = [self associationWords];
        CGFloat tagAlpha = YYIProgress(elapsed, kChineseCommitAt, 160.0);
        for (NSInteger index = 0; index < (NSInteger)words.count; index++) {
            NSString *word = words[index];
            CGFloat alpha = YYIProgress(elapsed, kChineseCommitAt + index * kChineseAssocStagger, 200.0);
            if (alpha <= 0) {
                continue;
            }
            CGFloat textWidth = YYITextWidth(word, candidateFont);
            if (x + textWidth > rightLimit && index > 0) {
                break;
            }
            CGFloat baseline = candidateBaseline + (1.0 - alpha) * 4.0;
            YYIDrawText(ctx, word, x, baseline, YYITextAlignmentLeft, candidateFont, [textColor colorWithAlphaComponent:alpha], 0);
            x += textWidth + 16.0;
        }
        if (tagText) {
            CGFloat tagTop = candidateCenter - tagHeight / 2.0;
            YYIFillRoundedRect(ctx, CGRectMake(tagLeft, tagTop, tagWidth, tagHeight), tagHeight / 2.0, [accent colorWithAlphaComponent:tagAlpha]);
            CGFloat tagBaseline = YYIBaselineForCenter(tagFont, candidateCenter);
            YYIDrawText(ctx, tagText, tagLeft + tagWidth / 2.0, tagBaseline, YYITextAlignmentCenter, tagFont, [[UIColor whiteColor] colorWithAlphaComponent:tagAlpha], 0);
        }
    }

    UIFont *captionFont = [UIFont systemFontOfSize:MAX(10.5, 10.0)];
    CGFloat captionBaseline = height - padding - 2.0;
    NSString *caption = [self captionText:elapsed];
    YYIDrawText(ctx, caption, padding, captionBaseline, YYITextAlignmentLeft, captionFont, labelColor, width - padding * 2.0);
}

- (BOOL)onPreviewClickAtPoint:(CGPoint)point elapsed:(NSTimeInterval)elapsed {
    if (elapsed < kChineseCandidatesAt) {
        [self seekTo:kChineseCandidatesAt + 120.0];
        return YES;
    }
    if (elapsed < kChineseCommitAt) {
        [self seekTo:kChineseCommitAt + 80.0];
        return YES;
    }
    return NO;
}

@end

#pragma mark - YYIDoublePinyinPreviewView

static NSDictionary<NSNumber *, NSString *> *YYIFlyMnemonic(void) {
    static NSDictionary *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @45: @"iu", @51: @"ei", @46: @"uan van", @48: @"ue ve", @53: @"un vn",
            @49: @"sh", @37: @"ch", @43: @"uo", @44: @"ie", @47: @"iong ong",
            @32: @"ai", @34: @"en", @35: @"eng", @36: @"ang", @38: @"an",
            @39: @"ing uai", @40: @"iang uang", @54: @"ou", @52: @"ia ua", @31: @"ao",
            @50: @"ui zh", @30: @"in", @42: @"iao", @41: @"ian",
        };
    });
    return map;
}

static NSDictionary<NSNumber *, NSString *> *YYINaturalMnemonic(void) {
    static NSDictionary *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @45: @"iu", @51: @"ia ua", @46: @"uan van", @48: @"ue ve", @53: @"uai ing",
            @49: @"sh", @37: @"ch", @43: @"uo", @44: @"un vn", @47: @"iong ong",
            @32: @"iang uang", @34: @"en", @35: @"eng", @36: @"ang", @38: @"an",
            @39: @"ao", @40: @"ai", @54: @"ei", @52: @"ie", @31: @"iao",
            @50: @"ui zh", @30: @"ou", @42: @"in", @41: @"ian",
        };
    });
    return map;
}

static NSDictionary<NSNumber *, NSString *> *YYIAbcMnemonic(void) {
    static NSDictionary *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @45: @"ei", @51: @"ian", @33: @"ch", @46: @"iu er", @48: @"iang uang",
            @53: @"ing", @43: @"uo", @44: @"uan", @29: @"zh", @47: @"iong ong",
            @32: @"ia ua", @34: @"en", @35: @"eng", @36: @"ang", @38: @"an",
            @39: @"ao", @40: @"ai", @54: @"iao", @52: @"ie", @31: @"in uai",
            @50: @"ve sh", @30: @"ou", @42: @"un", @41: @"ue ui",
        };
    });
    return map;
}

static NSDictionary<NSNumber *, NSString *> *YYIZiguangMnemonic(void) {
    static NSDictionary *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @45: @"ao", @51: @"en", @46: @"an", @48: @"eng", @53: @"in uai",
            @49: @"zh", @37: @"sh", @43: @"uo", @44: @"ai", @29: @"ch",
            @47: @"ang", @32: @"ie", @34: @"ian", @35: @"iang uang", @36: @"ong iong",
            @38: @"iu er", @39: @"ei", @40: @"uan", @54: @"ou", @52: @"ia ua",
            @30: @"iao", @42: @"ui ve ue", @41: @"un",
        };
    });
    return map;
}

static NSDictionary<NSNumber *, NSString *> *YYIMSMnemonic(void) {
    static NSDictionary *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @45: @"iu", @51: @"ia ua", @46: @"uan er", @48: @"ue", @53: @"uai v",
            @49: @"sh", @37: @"ch", @43: @"uo", @44: @"un", @47: @"ong iong",
            @32: @"iang uang", @34: @"en", @35: @"eng", @36: @"ang", @38: @"an",
            @39: @"ao", @40: @"ai", @54: @"ei", @52: @"ie", @31: @"iao",
            @50: @"ve ui zh", @30: @"ou", @42: @"in", @41: @"ian",
        };
    });
    return map;
}

static NSDictionary<NSNumber *, NSString *> *YYISogouMnemonic(void) {
    static NSDictionary *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @45: @"iu", @51: @"ia ua", @46: @"uan er", @48: @"ue ve", @53: @"uai v",
            @49: @"sh", @37: @"ch", @43: @"uo", @44: @"un", @47: @"ong iong",
            @32: @"iang uang", @34: @"en", @35: @"eng", @36: @"ang", @38: @"an",
            @39: @"ao", @40: @"ai", @54: @"ei", @52: @"ie", @31: @"iao",
            @50: @"ui zh", @30: @"ou", @42: @"in", @41: @"ian",
        };
    });
    return map;
}

static NSDictionary<NSNumber *, NSString *> *YYIMnemonicForSchema(NSString *schema) {
    if ([schema isEqualToString:@"natural"]) return YYINaturalMnemonic();
    if ([schema isEqualToString:@"abc"]) return YYIAbcMnemonic();
    if ([schema isEqualToString:@"ziguang"]) return YYIZiguangMnemonic();
    if ([schema isEqualToString:@"mspy"]) return YYIMSMnemonic();
    if ([schema isEqualToString:@"sogou"]) return YYISogouMnemonic();
    return YYIFlyMnemonic();
}

static NSInteger YYIFindKey(NSDictionary<NSNumber *, NSString *> *map, NSString *token) {
    for (NSNumber *code in map) {
        NSString *mnemonic = map[code];
        for (NSString *part in [mnemonic componentsSeparatedByString:@" "]) {
            if ([part caseInsensitiveCompare:token] == NSOrderedSame) {
                return code.integerValue;
            }
        }
    }
    return -1;
}

static NSString *YYILetterOf(NSInteger code) {
    unichar ch = (unichar)('A' + (code - 29));
    return [NSString stringWithCharacters:&ch length:1];
}

@implementation YYIDoublePinyinPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _schemaIdentifier = @"flypy";
        _showMnemonic = YES;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)previewCycleDurationMs {
    return 4600.0;
}

- (NSTimeInterval)idleTimeMs {
    return 2300.0;
}

- (CGFloat)previewHeight {
    return 198.0;
}

- (void)setSchemaIdentifier:(NSString *)schemaIdentifier {
    NSString *value = [schemaIdentifier copy];
    if (![_schemaIdentifier isEqualToString:value]) {
        _schemaIdentifier = value;
        [self restart];
    }
}

- (void)setShowMnemonic:(BOOL)showMnemonic {
    if (_showMnemonic != showMnemonic) {
        _showMnemonic = showMnemonic;
        [self restart];
    }
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *fieldColor = YYIColorForView(self, [UIColor yyi_fieldBackgroundColor]);
    UIColor *cardColor = YYIColorForView(self, [UIColor yyi_cardBackgroundColor]);
    UIColor *labelColor = YYIColorForView(self, [UIColor yyi_detailColor]);
    UIColor *titleColor = YYIColorForView(self, [UIColor yyi_textColor]);
    UIColor *barColor = YYIColorForView(self, [UIColor yyi_grayColor]);

    CGFloat padding = 12.0;
    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, fieldColor);

    NSDictionary<NSNumber *, NSString *> *mnemonicMap = YYIMnemonicForSchema(self.schemaIdentifier);
    NSInteger shKey = YYIFindKey(mnemonicMap, @"sh");
    if (shKey < 0) {
        shKey = 49;
    }
    NSInteger uangKey = YYIFindKey(mnemonicMap, @"uang");
    if (uangKey < 0) {
        uangKey = 40;
    }
    NSInteger firstCode = shKey;
    NSInteger secondCode = uangKey;
    NSString *firstLetter = YYILetterOf(firstCode);
    NSString *secondLetter = YYILetterOf(secondCode);
    NSString *keyString = [NSString stringWithFormat:@"%@%@", firstLetter.lowercaseString, secondLetter.lowercaseString];

    CGFloat composingTop = padding;
    CGFloat composingBottom = composingTop + 22.0;
    NSTimeInterval candidateAt = 1620.0;
    if (elapsed >= candidateAt) {
        UIFont *composingFont = [UIFont systemFontOfSize:13.0];
        CGFloat composingBaseline = YYIBaselineForCenter(composingFont, (composingTop + composingBottom) / 2.0);
        YYIDrawText(ctx, keyString, padding + 2.0, composingBaseline, YYITextAlignmentLeft, composingFont, accent, 0);
        UIFont *modeFont = [UIFont systemFontOfSize:10.0];
        NSString *modeLabel = @"双拼按键串";
        YYIDrawText(ctx, modeLabel, width - padding - 2.0, YYIBaselineForCenter(modeFont, (composingTop + composingBottom) / 2.0), YYITextAlignmentRight, modeFont, labelColor, (width - padding * 2.0) * 0.5);
    }

    CGFloat barTop = composingBottom + 6.0;
    CGFloat barBottom = barTop + 30.0;
    CGFloat keysTop = barBottom + 6.0;
    CGFloat keyHeight = 28.0;
    CGFloat keyGap = 3.0;
    CGFloat rowGap = 3.0;
    CGFloat keyboardWidth = width - padding * 2.0;
    NSInteger maxColumns = 10;
    CGFloat keyWidth = (keyboardWidth - keyGap * (maxColumns - 1)) / maxColumns;

    YYIFillRoundedRect(ctx, CGRectMake(padding, barTop, width - padding * 2.0, barBottom - barTop), 8.0, barColor);

    NSTimeInterval selectAt = 2080.0;
    UIFont *candidateFont = [UIFont systemFontOfSize:15.0];
    UIFont *selectedFont = candidateFont;
    CGFloat candidateBaseline = YYIBaselineForCenter(candidateFont, (barTop + barBottom) / 2.0);
    NSArray<NSString *> *candidates = @[@"双", @"爽", @"霜", @"双十一"];
    if (elapsed >= candidateAt) {
        CGFloat appear = YYIProgress(elapsed, candidateAt, 160.0);
        CGFloat selectProgress = YYIProgress(elapsed, selectAt, 180.0);
        CGFloat x = padding + 12.0;
        CGFloat rightLimit = width - padding - 10.0;
        for (NSInteger index = 0; index < (NSInteger)candidates.count; index++) {
            NSString *word = candidates[index];
            BOOL selected = (index == 0 && selectProgress > 0);
            CGFloat textWidth = YYITextWidth(word, selected ? selectedFont : candidateFont);
            if (x + textWidth > rightLimit && index > 0) {
                break;
            }
            if (selected) {
                UIColor *highlight = [accent colorWithAlphaComponent:selectProgress * 235.0 / 255.0];
                CGFloat padH = 8.0;
                CGRect highlightRect = CGRectMake(x - padH, barTop + 4.0, MIN(x + textWidth + padH, rightLimit + padH) - (x - padH), (barBottom - 4.0) - (barTop + 4.0));
                YYIFillRoundedRect(ctx, highlightRect, 6.0, highlight);
                YYIDrawText(ctx, word, x, candidateBaseline, YYITextAlignmentLeft, selectedFont, [UIColor whiteColor], 0);
            } else {
                CGFloat alpha = (index == 0) ? 1.0 : appear;
                YYIDrawText(ctx, word, x, candidateBaseline, YYITextAlignmentLeft, candidateFont, [titleColor colorWithAlphaComponent:alpha], 0);
            }
            x += textWidth + 16.0;
        }
    }

    CGFloat firstPress = (elapsed >= 260.0 && elapsed <= 900.0) ? YYIProgressInOut(elapsed, 260.0, 900.0) : 0;
    CGFloat secondPress = (elapsed >= 920.0 && elapsed <= 1560.0) ? YYIProgressInOut(elapsed, 920.0, 1560.0) : 0;

    UIFont *keyFont = [UIFont systemFontOfSize:11.5];
    UIFont *mnemonicFont = [UIFont systemFontOfSize:6.2];
    NSArray<NSArray<NSNumber *> *> *rows = @[
        @[@45, @51, @33, @46, @48, @53, @49, @37, @43, @44],
        @[@29, @47, @32, @34, @35, @36, @38, @39, @40],
        @[@54, @52, @31, @50, @30, @42, @41],
    ];
    for (NSInteger rowIndex = 0; rowIndex < (NSInteger)rows.count; rowIndex++) {
        NSArray<NSNumber *> *rowCodes = rows[rowIndex];
        CGFloat rowWidth = keyWidth * rowCodes.count + keyGap * (rowCodes.count - 1);
        CGFloat rowLeft = padding + (keyboardWidth - rowWidth) / 2.0;
        CGFloat top = keysTop + rowIndex * (keyHeight + rowGap);
        for (NSInteger colIndex = 0; colIndex < (NSInteger)rowCodes.count; colIndex++) {
            NSInteger code = rowCodes[colIndex].integerValue;
            CGFloat left = rowLeft + colIndex * (keyWidth + keyGap);
            BOOL pressed = (code == firstCode && firstPress > 0) || (code == secondCode && secondPress > 0);
            CGFloat scale = 1.0;
            if (code == firstCode) {
                scale += 0.12 * firstPress;
            } else if (code == secondCode) {
                scale += 0.12 * secondPress;
            }
            CGFloat cx = left + keyWidth / 2.0;
            CGFloat cy = top + keyHeight / 2.0;
            CGFloat halfW = keyWidth / 2.0 * scale;
            CGFloat halfH = keyHeight / 2.0 * scale;
            YYIFillRoundedRect(ctx, CGRectMake(cx - halfW, cy - halfH, halfW * 2.0, halfH * 2.0), 4.0, pressed ? accent : cardColor);

            NSString *letter = YYILetterOf(code);
            NSString *mnemonic = mnemonicMap[@(code)];
            NSMutableArray<NSString *> *tokens = [NSMutableArray array];
            for (NSString *part in [mnemonic componentsSeparatedByString:@" "]) {
                if (part.length > 0) {
                    [tokens addObject:part];
                }
            }
            BOOL hasMnemonic = self.showMnemonic && tokens.count > 0;
            CGFloat letterBaseline = hasMnemonic
                ? (top + keyHeight * 0.40)
                : YYIBaselineForCenter(keyFont, cy);
            YYIDrawText(ctx, letter, cx, letterBaseline, YYITextAlignmentCenter, keyFont, pressed ? [UIColor whiteColor] : titleColor, keyWidth - 2.0);
            if (hasMnemonic) {
                UIColor *mnemonicColor = pressed ? [[UIColor whiteColor] colorWithAlphaComponent:235.0 / 255.0] : labelColor;
                CGFloat lineHeight = 6.8;
                NSInteger tokenCount = MIN((NSInteger)tokens.count, 2);
                CGFloat startBaseline = top + keyHeight * 0.40 + lineHeight;
                for (NSInteger tokenIndex = 0; tokenIndex < tokenCount; tokenIndex++) {
                    YYIDrawText(ctx, tokens[tokenIndex], cx, startBaseline + tokenIndex * lineHeight, YYITextAlignmentCenter, mnemonicFont, mnemonicColor, keyWidth - 2.0);
                }
            }
        }
    }

    UIFont *captionFont = [UIFont systemFontOfSize:10.5];
    CGFloat captionBaseline = height - padding - 1.0;
    NSString *caption;
    if (elapsed < 260.0) {
        caption = @"输入 shuang";
    } else if (elapsed < 920.0) {
        caption = [NSString stringWithFormat:@"按下首键 %@（sh）", firstLetter];
    } else if (elapsed < 1560.0) {
        caption = [NSString stringWithFormat:@"按下次键 %@（uang）", secondLetter];
    } else {
        caption = [NSString stringWithFormat:@"双拼按键 %@", keyString];
    }
    YYIDrawText(ctx, caption, padding, captionBaseline, YYITextAlignmentLeft, captionFont, labelColor, width - padding * 2.0);
}

@end

#pragma mark - YYIEnglishInputPreviewView

static NSString * const kYYIEnglishPreviewWord = @"hello";
static NSString * const kYYIEnglishPreviewPrefix = @"hel";
static const NSTimeInterval kYYIEnglishPreviewTypingStart = 200.0;
static const NSTimeInterval kYYIEnglishPreviewCharInterval = 240.0;
static const NSTimeInterval kYYIEnglishPreviewCandidatesAt = 1000.0;
static const NSTimeInterval kYYIEnglishPreviewSelectAt = 1600.0;
static const NSTimeInterval kYYIEnglishPreviewCommitAt = 2100.0;

static NSInteger YYIEnglishPreviewTypedCount(NSTimeInterval elapsed, NSInteger total) {
    if (elapsed < kYYIEnglishPreviewTypingStart) {
        return 0;
    }
    NSInteger count = (NSInteger)((elapsed - kYYIEnglishPreviewTypingStart) / kYYIEnglishPreviewCharInterval) + 1;
    return MIN(MAX(count, 0), total);
}

@implementation YYIEnglishInputPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _completionEnabled = YES;
        _spaceAuto = NO;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)previewCycleDurationMs {
    return 4800.0;
}

- (NSTimeInterval)idleTimeMs {
    return 1800.0;
}

- (CGFloat)previewHeight {
    return 132.0;
}

- (void)setCompletionEnabled:(BOOL)completionEnabled {
    if (_completionEnabled != completionEnabled) {
        _completionEnabled = completionEnabled;
        [self restart];
    }
}

- (void)setSpaceAuto:(BOOL)spaceAuto {
    if (_spaceAuto != spaceAuto) {
        _spaceAuto = spaceAuto;
        [self restart];
    }
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *fieldColor = YYIColorForView(self, [UIColor yyi_fieldBackgroundColor]);
    UIColor *cardColor = YYIColorForView(self, [UIColor yyi_cardBackgroundColor]);
    UIColor *labelColor = YYIColorForView(self, [UIColor yyi_detailColor]);
    UIColor *barColor = YYIColorForView(self, [UIColor yyi_grayColor]);
    UIColor *textColor = YYIColorForView(self, [UIColor yyi_textColor]);

    CGFloat padding = 12.0;
    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, fieldColor);

    CGFloat fieldTop = padding;
    CGFloat fieldBottom = fieldTop + 34.0;
    YYIFillRoundedRect(ctx, CGRectMake(padding, fieldTop, width - padding * 2.0, fieldBottom - fieldTop), 8.0, cardColor);

    CGFloat barTop = fieldBottom + 8.0;
    CGFloat barBottom = barTop + 42.0;
    YYIFillRoundedRect(ctx, CGRectMake(padding, barTop, width - padding * 2.0, barBottom - barTop), 8.0, barColor);

    NSString *committed = @"";
    NSString *composing = @"";
    if (self.completionEnabled) {
        if (elapsed >= kYYIEnglishPreviewCommitAt) {
            committed = kYYIEnglishPreviewWord;
        } else {
            composing = [kYYIEnglishPreviewWord substringToIndex:
                YYIEnglishPreviewTypedCount(elapsed, (NSInteger)kYYIEnglishPreviewPrefix.length)];
        }
    } else {
        committed = [kYYIEnglishPreviewWord substringToIndex:
            YYIEnglishPreviewTypedCount(elapsed, (NSInteger)kYYIEnglishPreviewWord.length)];
    }

    UIFont *committedFont = [UIFont systemFontOfSize:15.0];
    CGFloat textCenterY = (fieldTop + fieldBottom) / 2.0;
    CGFloat committedBaseline = YYIBaselineForCenter(committedFont, textCenterY);
    CGFloat cursorX = padding + 10.0;
    if (committed.length > 0) {
        YYIDrawText(ctx, committed, cursorX, committedBaseline, YYITextAlignmentLeft, committedFont, textColor, 0);
        cursorX += YYITextWidth(committed, committedFont);
    }

    if (self.completionEnabled && elapsed >= kYYIEnglishPreviewCommitAt && self.spaceAuto) {
        CGFloat spaceAlpha = YYIProgress(elapsed, kYYIEnglishPreviewCommitAt, 220.0) * 70.0 / 255.0;
        CGFloat spaceWidth = YYITextWidth(@" ", committedFont);
        YYIFillRoundedRect(ctx, CGRectMake(cursorX, textCenterY - 9.0, spaceWidth, 18.0), 3.0,
                           [accent colorWithAlphaComponent:spaceAlpha]);
        cursorX += spaceWidth;
    }

    UIFont *composingFont = [UIFont systemFontOfSize:13.0];
    if (composing.length > 0) {
        YYIDrawText(ctx, composing, cursorX, YYIBaselineForCenter(composingFont, textCenterY),
                    YYITextAlignmentLeft, composingFont, accent, 0);
        cursorX += YYITextWidth(composing, composingFont);
    }
    if (((NSInteger)(elapsed / 480.0)) % 2 == 0) {
        YYIFillRect(ctx, CGRectMake(cursorX + 1.5, textCenterY - 8.0, 1.6, 16.0), accent);
    }

    if (!self.completionEnabled) {
        UIFont *modeFont = [UIFont systemFontOfSize:13.0];
        CGFloat modeBaseline = YYIBaselineForCenter(modeFont, (barTop + barBottom) / 2.0);
        YYIDrawText(ctx, @"直输模式", padding + 12.0, modeBaseline, YYITextAlignmentLeft, modeFont,
                    [textColor colorWithAlphaComponent:150.0 / 255.0], width - padding * 2.0 - 24.0);
    } else if (elapsed >= kYYIEnglishPreviewCandidatesAt) {
        NSArray<NSString *> *candidates = @[@"hello", @"help", @"hell", @"helmet"];
        CGFloat appear = YYIProgress(elapsed, kYYIEnglishPreviewCandidatesAt, 160.0);
        CGFloat selectProgress = YYIProgress(elapsed, kYYIEnglishPreviewSelectAt, 180.0);
        BOOL committedNow = elapsed >= kYYIEnglishPreviewCommitAt;
        NSString *tagText = committedNow ? nil : @"补全";
        UIFont *candidateFont = [UIFont systemFontOfSize:17.0];
        UIFont *tagFont = [UIFont systemFontOfSize:10.0];
        CGFloat candidateBaseline = YYIBaselineForCenter(candidateFont, (barTop + barBottom) / 2.0);
        CGFloat tagPad = 7.0;
        CGFloat tagHeight = 18.0;
        CGFloat tagWidth = tagText ? (YYITextWidth(tagText, tagFont) + tagPad * 2.0) : 0.0;
        CGFloat tagLeft = width - padding - 8.0 - tagWidth;
        CGFloat rightLimit = tagText ? tagLeft - 8.0 : width - padding - 8.0;

        CGFloat x = padding + 12.0;
        for (NSInteger index = 0; index < (NSInteger)candidates.count; index++) {
            NSString *word = candidates[index];
            BOOL selected = (index == 0 && selectProgress > 0 && !committedNow);
            CGFloat textWidth = YYITextWidth(word, candidateFont);
            if (x + textWidth > rightLimit && index > 0) {
                break;
            }
            if (selected) {
                UIColor *highlight = [accent colorWithAlphaComponent:selectProgress * 235.0 / 255.0];
                CGFloat padH = 8.0;
                CGFloat left = x - padH;
                CGFloat right = MIN(x + textWidth + padH, rightLimit + padH);
                CGFloat highlightBottom = barBottom - 6.0;
                CGFloat highlightTop = barTop + 6.0;
                YYIFillRoundedRect(ctx, CGRectMake(left, highlightTop, right - left, highlightBottom - highlightTop),
                                   6.0, highlight);
                YYIDrawText(ctx, word, x, candidateBaseline, YYITextAlignmentLeft, candidateFont,
                            [UIColor whiteColor], 0);
            } else {
                CGFloat fadeOut = committedNow ? 1.0 - YYIProgress(elapsed, kYYIEnglishPreviewCommitAt, 260.0) : 1.0;
                CGFloat alpha = (index == 0 ? 1.0 : appear) * fadeOut;
                YYIDrawText(ctx, word, x, candidateBaseline, YYITextAlignmentLeft, candidateFont,
                            [textColor colorWithAlphaComponent:alpha], 0);
            }
            x += textWidth + 14.0;
        }
        if (tagText) {
            CGFloat alpha = YYIProgress(elapsed, kYYIEnglishPreviewCandidatesAt, 160.0);
            CGFloat tagTop = (barTop + barBottom) / 2.0 - tagHeight / 2.0;
            YYIFillRoundedRect(ctx, CGRectMake(tagLeft, tagTop, tagWidth, tagHeight), tagHeight / 2.0,
                               [accent colorWithAlphaComponent:alpha]);
            YYIDrawText(ctx, tagText, tagLeft + tagWidth / 2.0,
                        YYIBaselineForCenter(tagFont, (barTop + barBottom) / 2.0),
                        YYITextAlignmentCenter, tagFont, [UIColor whiteColor], 0);
        }
    }

    UIFont *captionFont = [UIFont systemFontOfSize:10.5];
    CGFloat captionBaseline = height - padding - 1.0;
    NSString *caption;
    if (!self.completionEnabled) {
        caption = @"拼写模式已关闭：按键直接上屏";
    } else if (elapsed < kYYIEnglishPreviewCandidatesAt) {
        caption = [NSString stringWithFormat:@"输入 %@", kYYIEnglishPreviewPrefix];
    } else if (elapsed < kYYIEnglishPreviewCommitAt) {
        caption = [NSString stringWithFormat:@"选择候选「%@」", kYYIEnglishPreviewWord];
    } else if (self.spaceAuto) {
        caption = @"选择候选后自动追加空格";
    } else {
        caption = @"选择候选后不追加空格";
    }
    YYIDrawText(ctx, caption, padding, captionBaseline, YYITextAlignmentLeft, captionFont, labelColor,
                width - padding * 2.0);
}

- (BOOL)onPreviewClickAtPoint:(CGPoint)point elapsed:(NSTimeInterval)elapsed {
    if (self.completionEnabled && elapsed < kYYIEnglishPreviewCommitAt) {
        [self seekTo:kYYIEnglishPreviewCommitAt + 60.0];
        return YES;
    }
    return NO;
}

@end

#pragma mark - YYIEmojiInputPreviewView

@implementation YYIEmojiInputPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _showEmoji = YES;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)previewCycleDurationMs {
    return 4200.0;
}

- (NSTimeInterval)idleTimeMs {
    return 2000.0;
}

- (CGFloat)previewHeight {
    return 112.0;
}

- (void)setShowEmoji:(BOOL)showEmoji {
    if (_showEmoji != showEmoji) {
        _showEmoji = showEmoji;
        [self restart];
    }
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *fieldColor = YYIColorForView(self, [UIColor yyi_fieldBackgroundColor]);
    UIColor *labelColor = YYIColorForView(self, [UIColor yyi_detailColor]);
    UIColor *barColor = YYIColorForView(self, [UIColor yyi_grayColor]);
    UIColor *textColor = YYIColorForView(self, [UIColor yyi_textColor]);

    CGFloat padding = 12.0;
    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, fieldColor);
    CGFloat composingTop = padding;
    CGFloat composingBottom = composingTop + 22.0;
    CGFloat barTop = composingBottom + 2.0;
    CGFloat barBottom = barTop + 42.0;
    YYIFillRoundedRect(ctx, CGRectMake(padding, barTop, width - padding * 2.0, barBottom - barTop), 8.0, barColor);

    UIFont *composingFont = [UIFont systemFontOfSize:13.0];
    NSInteger typed;
    if (elapsed < 220.0) {
        typed = 0;
    } else if (elapsed < 460.0) {
        typed = 1;
    } else {
        typed = 2;
    }
    NSString *composing = [@"ai" substringToIndex:typed];
    CGFloat composingCenter = (composingTop + composingBottom) / 2.0;
    CGFloat baseline = YYIBaselineForCenter(composingFont, composingCenter);
    CGFloat textLeft = padding + 10.0;
    YYIDrawText(ctx, composing, textLeft, baseline, YYITextAlignmentLeft, composingFont, accent, 0);
    if (((NSInteger)(elapsed / 480.0)) % 2 == 0) {
        CGFloat cursorX = textLeft + YYITextWidth(composing, composingFont) + 2.0;
        CGFloat cursorHeight = 16.0;
        YYIFillRect(ctx, CGRectMake(cursorX, composingCenter - cursorHeight / 2.0, 1.6, cursorHeight), accent);
    }

    UIFont *candidateFont = [UIFont systemFontOfSize:17.0];
    CGFloat candidateBaseline = YYIBaselineForCenter(candidateFont, (barTop + barBottom) / 2.0);
    NSArray<NSString *> *candidates = @[@"爱", @"哎", @"埃"];
    CGFloat appear = YYIProgress(elapsed, 700.0, 160.0);
    CGFloat x = padding + 12.0;
    CGFloat rightLimit = width - padding - 10.0;
    if (elapsed >= 700.0) {
        for (NSString *word in candidates) {
            CGFloat textWidth = YYITextWidth(word, candidateFont);
            if (x + textWidth > rightLimit) {
                break;
            }
            YYIDrawText(ctx, word, x, candidateBaseline, YYITextAlignmentLeft, candidateFont, [textColor colorWithAlphaComponent:appear], 0);
            x += textWidth + 16.0;
        }
        if (self.showEmoji) {
            NSArray<NSString *> *emojis = @[@"😀", @"😍"];
            for (NSInteger index = 0; index < (NSInteger)emojis.count; index++) {
                NSString *emoji = emojis[index];
                CGFloat pop = YYIProgress(elapsed, 1250.0 + index * 220.0, 200.0);
                if (pop <= 0) {
                    continue;
                }
                CGFloat scaledSize = 18.0 * (0.75 + 0.25 * pop);
                UIFont *popFont = [UIFont systemFontOfSize:scaledSize];
                CGFloat textWidth = YYITextWidth(emoji, popFont);
                if (x + textWidth > rightLimit) {
                    continue;
                }
                CGFloat emojiBaseline = candidateBaseline + (1.0 - pop) * 4.0;
                YYIDrawText(ctx, emoji, x, emojiBaseline, YYITextAlignmentLeft, popFont, [textColor colorWithAlphaComponent:pop], 0);
                x += textWidth + 12.0;
            }
        }
    }

    UIFont *captionFont = [UIFont systemFontOfSize:10.5];
    CGFloat captionBaseline = height - padding - 1.0;
    NSString *caption = self.showEmoji ? @"候选栏追加 Emoji 表情" : @"仅显示文字候选，不显示 Emoji";
    YYIDrawText(ctx, caption, padding, captionBaseline, YYITextAlignmentLeft, captionFont, labelColor, width - padding * 2.0);
}

@end

#pragma mark - YYICandidatePreviewView

@implementation YYICandidatePreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _candidateSizeDp = 24.0;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)previewCycleDurationMs {
    return 3800.0;
}

- (NSTimeInterval)idleTimeMs {
    return 1000.0;
}

- (CGFloat)previewHeight {
    return MIN(MAX(self.candidateSizeDp * 2.2 + 10.0, 50.0), 96.0);
}

- (void)setCandidateSizeDp:(CGFloat)candidateSizeDp {
    if (_candidateSizeDp != candidateSizeDp) {
        _candidateSizeDp = candidateSizeDp;
        [self invalidateIntrinsicContentSize];
        [self setNeedsDisplay];
    }
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *textColor = YYIColorForView(self, [UIColor yyi_textColor]);
    UIColor *barColor = YYIColorForView(self, [UIColor yyi_grayColor]);

    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, barColor);

    CGFloat padding = 12.0;
    CGFloat composingArea = height * 0.34;
    CGFloat candidatesArea = height - composingArea;

    UIFont *composingFont = [UIFont systemFontOfSize:MAX(self.candidateSizeDp * 0.53, 10.0)];
    CGFloat composingBaseline = YYIBaselineForCenter(composingFont, composingArea / 2.0);
    YYIDrawText(ctx, @"zhong'guo", padding, composingBaseline, YYITextAlignmentLeft, composingFont, [textColor colorWithAlphaComponent:200.0 / 255.0], width - padding * 2.0);

    NSArray<NSString *> *candidates = @[@"中国", @"中国人", @"中等", @"中"];
    NSInteger selectedIndex = (NSInteger)((elapsed - 600.0) / 900.0);
    selectedIndex = MIN(MAX(selectedIndex, 0), (NSInteger)candidates.count - 1);
    CGFloat selectPulse;
    if (elapsed < 600.0) {
        selectPulse = 0;
    } else {
        double phase = fmod(elapsed - 600.0, 900.0);
        selectPulse = phase < 160.0 ? (CGFloat)(phase / 160.0) : 1.0;
    }

    UIFont *candidateFont = [UIFont systemFontOfSize:self.candidateSizeDp];
    UIFont *selectedFont = candidateFont;
    CGFloat candidateBaseline = YYIBaselineForCenter(candidateFont, composingArea + candidatesArea / 2.0);
    CGFloat x = padding;
    CGFloat rightLimit = width - padding;
    for (NSInteger index = 0; index < (NSInteger)candidates.count; index++) {
        NSString *candidate = candidates[index];
        BOOL selected = (index == selectedIndex && selectPulse > 0);
        CGFloat textWidth = YYITextWidth(candidate, selected ? selectedFont : candidateFont);
        if (x + textWidth > rightLimit && index > 0) {
            break;
        }
        if (selected) {
            UIColor *highlight = [accent colorWithAlphaComponent:selectPulse * 235.0 / 255.0];
            CGFloat padH = 7.0;
            CGFloat left = x - padH;
            CGFloat right = MIN(x + textWidth + padH, rightLimit);
            YYIFillRoundedRect(ctx, CGRectMake(left, composingArea + 4.0, right - left, (height - 4.0) - (composingArea + 4.0)), 6.0, highlight);
            YYIDrawText(ctx, candidate, x, candidateBaseline, YYITextAlignmentLeft, selectedFont, [UIColor whiteColor], 0);
        } else {
            YYIDrawText(ctx, candidate, x, candidateBaseline, YYITextAlignmentLeft, candidateFont, textColor, 0);
        }
        x += textWidth + 14.0;
    }
}

@end

#pragma mark - YYIInputAssistPreviewView

@implementation YYIInputAssistPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _spaceSwipeEnabled = YES;
        _swipeSpeed = 24;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)previewCycleDurationMs {
    return 4000.0;
}

- (NSTimeInterval)idleTimeMs {
    return 900.0;
}

- (CGFloat)previewHeight {
    return 168.0;
}

- (void)setSpaceSwipeEnabled:(BOOL)spaceSwipeEnabled {
    if (_spaceSwipeEnabled != spaceSwipeEnabled) {
        _spaceSwipeEnabled = spaceSwipeEnabled;
        [self restart];
    }
}

- (void)setSwipeSpeed:(NSInteger)swipeSpeed {
    NSInteger clamped = MIN(MAX(swipeSpeed, 1), 50);
    if (_swipeSpeed != clamped) {
        _swipeSpeed = clamped;
        [self setNeedsDisplay];
    }
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *fieldColor = YYIColorForView(self, [UIColor yyi_fieldBackgroundColor]);
    UIColor *cardColor = YYIColorForView(self, [UIColor yyi_cardBackgroundColor]);
    UIColor *labelColor = YYIColorForView(self, [UIColor yyi_detailColor]);
    UIColor *titleColor = YYIColorForView(self, [UIColor yyi_textColor]);

    CGFloat padding = 12.0;
    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, fieldColor);

    CGFloat innerWidth = width - padding * 2.0;
    CGFloat fieldTop = padding;
    CGFloat fieldHeight = 38.0;
    CGFloat fieldBottom = fieldTop + fieldHeight;
    YYIFillRoundedRect(ctx, CGRectMake(padding, fieldTop, innerWidth, fieldHeight), 8.0, cardColor);

    UIFont *titleFont = [UIFont systemFontOfSize:14.0];
    NSString *text = @"你好世界";
    CGFloat textLeft = padding + 12.0;
    CGFloat fieldCenter = (fieldTop + fieldBottom) / 2.0;
    CGFloat textBaseline = YYIBaselineForCenter(titleFont, fieldCenter);
    YYIDrawText(ctx, text, textLeft, textBaseline, YYITextAlignmentLeft, titleFont, titleColor, 0);
    CGFloat textWidth = YYITextWidth(text, titleFont);

    CGFloat sweep = YYIProgress(elapsed, 420.0, 640.0 + self.swipeSpeed * 48.0);
    CGFloat cursorX = self.spaceSwipeEnabled
        ? (textLeft + textWidth * YYIPingPong(sweep))
        : (textLeft + textWidth);
    CGFloat cursorHeight = 18.0;
    YYIFillRect(ctx, CGRectMake(cursorX + 1.5, fieldCenter - cursorHeight / 2.0, 1.8, cursorHeight), accent);

    CGFloat spaceTop = fieldBottom + 6.0;
    CGFloat spaceHeight = 26.0;
    CGFloat spaceBottom = spaceTop + spaceHeight;
    YYIFillRoundedRect(ctx, CGRectMake(padding, spaceTop, innerWidth, spaceHeight), 7.0, cardColor);
    UIFont *spaceFont = [UIFont systemFontOfSize:11.0];
    YYIDrawText(ctx, @"空格", width / 2.0, YYIBaselineForCenter(spaceFont, (spaceTop + spaceBottom) / 2.0), YYITextAlignmentCenter, spaceFont, labelColor, 0);
    if (self.spaceSwipeEnabled) {
        CGFloat dotRadius = 9.0;
        CGFloat dotMinX = padding + dotRadius + 4.0;
        CGFloat dotMaxX = width - padding - dotRadius - 4.0;
        CGFloat dotX = dotMinX + (dotMaxX - dotMinX) * YYIPingPong(sweep);
        CGFloat dotY = (spaceTop + spaceBottom) / 2.0;
        YYIFillCircle(ctx, CGPointMake(dotX, dotY), dotRadius, [accent colorWithAlphaComponent:70.0 / 255.0]);
        YYIFillCircle(ctx, CGPointMake(dotX, dotY), 3.2, accent);
    }

    CGFloat symbolTop = spaceBottom + 6.0;
    CGFloat symbolHeight = 32.0;
    NSArray<NSString *> *symbols = @[@",", @"。", @"?", @"！"];
    CGFloat gap = 5.0;
    CGFloat keyWidth = (innerWidth - gap * 3.0) / 4.0;
    UIFont *keyFont = [UIFont systemFontOfSize:14.0];
    for (NSInteger index = 0; index < (NSInteger)symbols.count; index++) {
        CGFloat left = padding + index * (keyWidth + gap);
        YYIFillRoundedRect(ctx, CGRectMake(left, symbolTop, keyWidth, symbolHeight), 6.0, cardColor);
        YYIDrawText(ctx, symbols[index], left + keyWidth / 2.0, YYIBaselineForCenter(keyFont, symbolTop + symbolHeight / 2.0), YYITextAlignmentCenter, keyFont, titleColor, 0);
    }

    UIFont *captionFont = [UIFont systemFontOfSize:10.5];
    CGFloat captionBaseline = height - padding - 1.0;
    NSString *caption = self.spaceSwipeEnabled
        ? [NSString stringWithFormat:@"空格滑动移光标 开 · 触发距离 %ld pt", (long)self.swipeSpeed]
        : @"空格滑动移光标 关";
    YYIDrawText(ctx, caption, padding, captionBaseline, YYITextAlignmentLeft, captionFont, labelColor, innerWidth);
}

@end

#pragma mark - YYIKeyPressPreviewView

static const NSTimeInterval kKeyTapStart = 160.0;
static const NSTimeInterval kKeyTapEnd = 760.0;
static const NSTimeInterval kKeyTapMid = 460.0;
static const NSTimeInterval kKeyLongPressStart = 1080.0;
static const NSTimeInterval kKeyLongPressStartQuick = 280.0;
static const NSTimeInterval kKeyPopupAppear = 140.0;
static const NSTimeInterval kKeyPopupHold = 1640.0;
static const NSTimeInterval kKeySlide1Start = 380.0;
static const NSTimeInterval kKeySlide1End = 660.0;
static const NSTimeInterval kKeySlide2Start = 860.0;
static const NSTimeInterval kKeySlide2End = 1240.0;

static NSString *YYISmallLabelForLetter(NSString *letter) {
    if ([letter isEqualToString:@"Q"]) return @"1";
    if ([letter isEqualToString:@"W"]) return @"2";
    if ([letter isEqualToString:@"E"]) return @"3";
    if ([letter isEqualToString:@"R"]) return @"4";
    if ([letter isEqualToString:@"T"]) return @"5";
    if ([letter isEqualToString:@"A"]) return @"-";
    if ([letter isEqualToString:@"S"]) return @"/";
    if ([letter isEqualToString:@"D"]) return @":";
    if ([letter isEqualToString:@"F"]) return @";";
    if ([letter isEqualToString:@"G"]) return @"(";
    return @"";
}

static void YYIDrawKeyBalloon(CGContextRef ctx, NSString *text, CGRect keyRect, CGFloat keyHeight, CGFloat anim, UIColor *popupColor, UIColor *titleColor) {
    if (CGRectIsEmpty(keyRect)) {
        return;
    }
    CGFloat alpha = MIN(MAX(anim, 0.0), 1.0);
    if (alpha <= 0.0) {
        return;
    }
    CGFloat scale = 0.92 + 0.08 * alpha;
    CGFloat left = CGRectGetMinX(keyRect);
    CGFloat right = CGRectGetMaxX(keyRect);
    CGFloat bottom = CGRectGetMinY(keyRect) - 1.0;
    CGFloat top = bottom - keyHeight;
    CGFloat cx = CGRectGetMidX(keyRect);
    CGFloat cy = (top + bottom) / 2.0;
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx, cx, bottom);
    CGContextScaleCTM(ctx, scale, scale);
    CGContextTranslateCTM(ctx, -cx, -bottom);
    YYIFillRoundedRect(ctx, CGRectMake(left, top, right - left, bottom - top), 5.0, [popupColor colorWithAlphaComponent:alpha]);
    UIFont *font = [UIFont systemFontOfSize:15.6];
    YYIDrawText(ctx, text, cx, YYIBaselineForCenter(font, cy), YYITextAlignmentCenter, font, [titleColor colorWithAlphaComponent:alpha], 0);
    CGContextRestoreGState(ctx);
}

static CGFloat YYIKeyFocusPositionAt(NSTimeInterval t, NSInteger initial, NSInteger rightTarget, NSInteger leftTarget) {
    if (t < kKeySlide1Start) {
        return initial;
    } else if (t < kKeySlide1End) {
        return YYILerp(initial, rightTarget, YYIEaseInOut(YYIProgress(t, kKeySlide1Start, kKeySlide1End - kKeySlide1Start)));
    } else if (t < kKeySlide2Start) {
        return rightTarget;
    } else if (t < kKeySlide2End) {
        return YYILerp(rightTarget, leftTarget, YYIEaseInOut(YYIProgress(t, kKeySlide2Start, kKeySlide2End - kKeySlide2Start)));
    }
    return leftTarget;
}

static void YYIDrawSelectionPopup(CGContextRef ctx, CGRect keyRect, CGFloat cellWidth, CGFloat cellHeight, CGFloat keyboardWidth, CGFloat keyboardLeft, NSArray<NSString *> *keys, CGFloat appear, NSTimeInterval popupElapsed, UIColor *accent, UIColor *popupColor, UIColor *titleColor) {
    if (CGRectIsEmpty(keyRect) || keys.count == 0) {
        return;
    }
    CGFloat alpha = MIN(MAX(appear, 0.0), 1.0);
    if (alpha <= 0.0) {
        return;
    }
    NSInteger columnCount = (NSInteger)keys.count;
    CGFloat leftSpace = CGRectGetMinX(keyRect) - keyboardLeft;
    CGFloat rightSpace = MAX(keyboardWidth - (CGRectGetMaxX(keyRect) - keyboardLeft), 0.0);
    NSInteger focusColumn = (columnCount - 1) / 2;
    while (cellWidth * focusColumn > leftSpace && focusColumn > 0) {
        focusColumn--;
    }
    while (cellWidth * (columnCount - focusColumn - 1) > rightSpace && focusColumn < columnCount - 1) {
        focusColumn++;
    }
    CGFloat offsetX = (CGRectGetWidth(keyRect) - cellWidth) / 2.0 - cellWidth * focusColumn;
    CGFloat popupLeft = CGRectGetMinX(keyRect) + offsetX;
    CGFloat popupBottom = CGRectGetMinY(keyRect) - 1.0;
    CGFloat popupTop = popupBottom - cellHeight;
    CGFloat popupRight = popupLeft + columnCount * cellWidth;

    NSInteger columnOrder[16];
    NSInteger order = 0;
    columnOrder[focusColumn] = order++;
    for (NSInteger i = 1; i < columnCount * 2; i++) {
        NSInteger sign = (i % 2 == 0) ? -1 : 1;
        NSInteger delta = (NSInteger)lroundf(i / 2.0f);
        NSInteger nextColumn = focusColumn + sign * delta;
        if (nextColumn < 0 || nextColumn >= columnCount) {
            continue;
        }
        columnOrder[nextColumn] = order++;
    }

    NSInteger rightTarget = MIN(focusColumn + 1, columnCount - 1);
    NSInteger leftTarget = MAX(focusColumn - 1, 0);
    CGFloat focusPos = YYIKeyFocusPositionAt(popupElapsed, focusColumn, rightTarget, leftTarget);
    NSInteger focusedColumn = (NSInteger)lroundf(focusPos);
    focusedColumn = MIN(MAX(focusedColumn, 0), columnCount - 1);

    CGFloat scale = 0.88 + 0.12 * YYIEaseOutQuadratic(alpha);
    CGFloat anchorX = CGRectGetMidX(keyRect);
    CGFloat anchorY = popupBottom;
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx, anchorX, anchorY);
    CGContextScaleCTM(ctx, scale, scale);
    CGContextTranslateCTM(ctx, -anchorX, -anchorY);

    YYIFillRoundedRect(ctx, CGRectMake(popupLeft, popupTop, popupRight - popupLeft, popupBottom - popupTop), 5.0, [popupColor colorWithAlphaComponent:alpha]);

    UIFont *popupFont = [UIFont systemFontOfSize:15.6];
    for (NSInteger visualColumn = 0; visualColumn < columnCount; visualColumn++) {
        NSString *label = keys[columnOrder[visualColumn]];
        CGFloat cellLeft = popupLeft + visualColumn * cellWidth;
        CGFloat cellRight = cellLeft + cellWidth;
        BOOL focused = (visualColumn == focusedColumn);
        if (focused) {
            YYIFillRoundedRect(ctx, CGRectMake(cellLeft, popupTop, cellWidth, cellHeight), 5.0, [accent colorWithAlphaComponent:alpha]);
        }
        UIColor *textColor = focused ? [UIColor whiteColor] : titleColor;
        YYIDrawText(ctx, label, (cellLeft + cellRight) / 2.0, YYIBaselineForCenter(popupFont, (popupTop + popupBottom) / 2.0), YYITextAlignmentCenter, popupFont, [textColor colorWithAlphaComponent:alpha], cellWidth);
    }
    CGContextRestoreGState(ctx);
}

@interface YYIKeyPressPreviewView ()
@property (nonatomic, assign) YYIKeyPressPreviewScenario scenario;
@end

@implementation YYIKeyPressPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _scenario = YYIKeyPressPreviewScenarioAll;
        _balloonShow = YES;
        _longPressTimeout = 400;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)longPressStart {
    return self.scenario == YYIKeyPressPreviewScenarioLongPress ? kKeyLongPressStartQuick : kKeyLongPressStart;
}

- (NSTimeInterval)previewCycleDurationMs {
    switch (self.scenario) {
        case YYIKeyPressPreviewScenarioTap:
            return kKeyTapEnd + 440.0;
        case YYIKeyPressPreviewScenarioLongPress:
            return kKeyLongPressStartQuick + (NSTimeInterval)self.longPressTimeout + kKeySlide2End + 600.0;
        case YYIKeyPressPreviewScenarioAll:
        default:
            return 3800.0;
    }
}

- (NSTimeInterval)idleTimeMs {
    switch (self.scenario) {
        case YYIKeyPressPreviewScenarioTap:
            return kKeyTapMid;
        case YYIKeyPressPreviewScenarioLongPress:
            return [self longPressStart] + (NSTimeInterval)self.longPressTimeout + kKeyPopupAppear + 80.0;
        case YYIKeyPressPreviewScenarioAll:
        default:
            return kKeyTapMid;
    }
}

- (CGFloat)previewHeight {
    return 160.0;
}

- (void)showScenario:(YYIKeyPressPreviewScenario)scenario {
    if (self.scenario != scenario) {
        self.scenario = scenario;
        [self restart];
    }
}

- (void)setBalloonShow:(BOOL)balloonShow {
    if (_balloonShow != balloonShow) {
        _balloonShow = balloonShow;
        [self restart];
    }
}

- (void)setLongPressTimeout:(NSInteger)longPressTimeout {
    NSInteger clamped = MIN(MAX(longPressTimeout, 100), 700);
    if (_longPressTimeout != clamped) {
        _longPressTimeout = clamped;
        [self setNeedsDisplay];
    }
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *fieldColor = YYIColorForView(self, [UIColor yyi_fieldBackgroundColor]);
    UIColor *cardColor = YYIColorForView(self, [UIColor yyi_cardBackgroundColor]);
    UIColor *labelColor = YYIColorForView(self, [UIColor yyi_detailColor]);
    UIColor *titleColor = YYIColorForView(self, [UIColor yyi_textColor]);
    UIColor *popupColor = YYIBlendColors(cardColor, titleColor, 0.14);

    CGFloat padding = 12.0;
    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, fieldColor);

    CGFloat innerWidth = width - padding * 2.0;
    CGFloat numberTop = padding;
    CGFloat numberHeight = 18.0;
    CGFloat keyboardTop = numberTop + numberHeight + 4.0;
    CGFloat keyHeight = 30.0;
    CGFloat keyGap = 4.0;
    CGFloat rowGap = 4.0;
    CGFloat keyWidth = (innerWidth - keyGap * 4.0) / 5.0;

    BOOL showTap = self.scenario != YYIKeyPressPreviewScenarioLongPress;
    BOOL showLongPress = self.scenario != YYIKeyPressPreviewScenarioTap;
    NSTimeInterval longPressStart = [self longPressStart];
    NSTimeInterval longPressEnd = longPressStart + (NSTimeInterval)self.longPressTimeout;
    NSTimeInterval longPressRelease = longPressEnd + kKeyPopupHold;
    BOOL longPressHolding = showLongPress && elapsed >= longPressStart && elapsed < longPressEnd;
    BOOL longPressPressed = showLongPress && elapsed >= longPressStart && elapsed < longPressRelease;
    CGFloat longPressDepth = longPressPressed ? YYIProgress(elapsed, longPressStart, 100.0) : 0;
    CGFloat tapPress = 0;
    if (showTap && elapsed >= kKeyTapStart && elapsed <= kKeyTapEnd) {
        if (elapsed <= kKeyTapMid) {
            tapPress = YYIProgress(elapsed, kKeyTapStart, kKeyTapMid - kKeyTapStart);
        } else {
            tapPress = 1.0 - YYIProgress(elapsed, kKeyTapMid, kKeyTapEnd - kKeyTapMid);
        }
    }

    NSArray<NSArray<NSString *> *> *rows = @[
        @[@"Q", @"W", @"E", @"R", @"T"],
        @[@"A", @"S", @"D", @"F", @"G"],
    ];
    UIFont *keyFont = [UIFont systemFontOfSize:13.0];
    UIFont *smallFont = [UIFont systemFontOfSize:8.5];
    CGRect tapKeyRect = CGRectZero;
    CGRect longKeyRect = CGRectZero;
    for (NSInteger rowIndex = 0; rowIndex < (NSInteger)rows.count; rowIndex++) {
        NSArray<NSString *> *row = rows[rowIndex];
        CGFloat top = keyboardTop + rowIndex * (keyHeight + rowGap);
        for (NSInteger colIndex = 0; colIndex < (NSInteger)row.count; colIndex++) {
            NSString *letter = row[colIndex];
            CGFloat left = padding + colIndex * (keyWidth + keyGap);
            BOOL isTapKey = [letter isEqualToString:@"A"];
            BOOL isLongKey = [letter isEqualToString:@"E"];
            BOOL pressed = (isTapKey && tapPress > 0.15) || (isLongKey && longPressPressed);
            CGFloat scale = 1.0;
            if (isTapKey) {
                scale = 1.0 - 0.06 * tapPress;
            } else if (isLongKey) {
                scale = 1.0 - 0.05 * longPressDepth;
            }
            CGFloat cx = left + keyWidth / 2.0;
            CGFloat cy = top + keyHeight / 2.0;
            CGFloat halfW = keyWidth / 2.0 * scale;
            CGFloat halfH = keyHeight / 2.0 * scale;
            YYIFillRoundedRect(ctx, CGRectMake(cx - halfW, cy - halfH, halfW * 2.0, halfH * 2.0), 5.0, pressed ? accent : cardColor);

            NSString *smallLabel = YYISmallLabelForLetter(letter);
            CGFloat mainCenterY = smallLabel.length > 0 ? cy + 2.5 : cy;
            YYIDrawText(ctx, letter, cx, YYIBaselineForCenter(keyFont, mainCenterY), YYITextAlignmentCenter, keyFont, pressed ? [UIColor whiteColor] : titleColor, 0);
            if (smallLabel.length > 0) {
                YYIDrawText(ctx, smallLabel, cx, YYIBaselineForCenter(smallFont, top + keyHeight * 0.24), YYITextAlignmentCenter, smallFont, pressed ? [UIColor whiteColor] : labelColor, 0);
            }

            if (isTapKey) {
                tapKeyRect = CGRectMake(left, top, keyWidth, keyHeight);
            }
            if (isLongKey) {
                longKeyRect = CGRectMake(left, top, keyWidth, keyHeight);
            }
        }
    }

    if (self.balloonShow) {
        if (showTap && elapsed >= kKeyTapStart && elapsed <= kKeyTapEnd) {
            CGFloat anim = YYIProgress(elapsed, kKeyTapStart, 90.0);
            YYIDrawKeyBalloon(ctx, @"A", tapKeyRect, keyHeight, anim, popupColor, titleColor);
        }
        if (self.scenario == YYIKeyPressPreviewScenarioAll && longPressHolding) {
            CGFloat anim = YYIProgress(elapsed, longPressStart, 90.0);
            YYIDrawKeyBalloon(ctx, @"E", longKeyRect, keyHeight, anim, popupColor, titleColor);
        }
    }

    if (showLongPress && longPressPressed && elapsed >= longPressEnd) {
        NSArray<NSString *> *popupKeys = @[YYISmallLabelForLetter(@"E"), @"e", @"E"];
        YYIDrawSelectionPopup(ctx,
                              longKeyRect,
                              keyWidth * 0.68,
                              keyHeight,
                              innerWidth,
                              padding,
                              popupKeys,
                              YYIProgress(elapsed, longPressEnd, kKeyPopupAppear),
                              elapsed - longPressEnd,
                              accent,
                              popupColor,
                              titleColor);
    }

    UIFont *captionFont = [UIFont systemFontOfSize:10.5];
    CGFloat captionBaseline = height - padding - 1.0;
    NSString *caption = [NSString stringWithFormat:@"气泡 %@ · 长按 %ld 毫秒", self.balloonShow ? @"开" : @"关", (long)self.longPressTimeout];
    YYIDrawText(ctx, caption, padding, captionBaseline, YYITextAlignmentLeft, captionFont, labelColor, width - padding * 2.0);
}

@end

#pragma mark - YYILx17LayoutPreviewView

@implementation YYILx17LayoutPreviewView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _leftPrefix = YES;
        self.accessibilityLabel = @"点击预览播放动画";
    }
    return self;
}

- (NSTimeInterval)previewCycleDurationMs {
    return 3600.0;
}

- (NSTimeInterval)idleTimeMs {
    return 1700.0;
}

- (CGFloat)previewHeight {
    return 150.0;
}

- (void)setLeftPrefix:(BOOL)leftPrefix {
    if (_leftPrefix != leftPrefix) {
        _leftPrefix = leftPrefix;
        [self restart];
    }
}

- (void)drawPreviewInContext:(CGContextRef)ctx size:(CGSize)size elapsed:(NSTimeInterval)elapsed {
    CGFloat width = size.width;
    CGFloat height = size.height;
    UIColor *accent = YYIColorForView(self, [UIColor yyi_accentColor]);
    UIColor *fieldColor = YYIColorForView(self, [UIColor yyi_fieldBackgroundColor]);
    UIColor *cardColor = YYIColorForView(self, [UIColor yyi_cardBackgroundColor]);
    UIColor *labelColor = YYIColorForView(self, [UIColor yyi_detailColor]);
    UIColor *titleColor = YYIColorForView(self, [UIColor yyi_textColor]);

    CGFloat padding = 12.0;
    YYIFillRoundedRect(ctx, CGRectMake(0, 0, width, height), 10.0, fieldColor);

    CGFloat innerWidth = width - padding * 2.0;
    CGFloat captionArea = 20.0;
    CGFloat keyboardTop = padding;
    CGFloat keyboardBottom = height - padding - captionArea;
    CGFloat gap = 4.0;
    CGFloat rowHeight = (keyboardBottom - keyboardTop - gap * 2.0) / 3.0;

    CGFloat prefixAppear = self.leftPrefix ? YYIEaseOutCubic(YYIProgress(elapsed, 160.0, 420.0)) : 0;
    CGFloat prefixWidth = innerWidth * 0.1457;
    CGFloat prefixShift = -(1.0 - prefixAppear) * (prefixWidth + gap);
    CGFloat keysLeft = self.leftPrefix ? padding + prefixWidth + gap : padding;
    CGFloat keysAreaWidth = width - padding - keysLeft;
    NSInteger cols = 6;
    CGFloat keyGap = 3.5;
    CGFloat keyWidth = (keysAreaWidth - keyGap * (cols - 1)) / cols;

    if (self.leftPrefix && prefixAppear > 0) {
        CGFloat left = padding + prefixShift;
        YYIFillRoundedRect(ctx, CGRectMake(left, keyboardTop, prefixWidth, keyboardBottom - keyboardTop), 7.0, [accent colorWithAlphaComponent:0.14 * prefixAppear]);
        CGFloat centerX = left + prefixWidth / 2.0;
        CGFloat centerY = (keyboardTop + keyboardBottom) / 2.0;
        NSArray<NSString *> *combos = nil;
        if (elapsed >= 1380.0) {
            combos = @[@"hen", @"pen", @"pin"];
        } else if (elapsed >= 930.0) {
            combos = @[@"h", @"p"];
        }
        if (combos == nil) {
            UIFont *prefixFont = [UIFont systemFontOfSize:10.0];
            CGFloat alpha = prefixAppear;
            CGFloat lineHeight = 14.0;
            NSArray<NSString *> *chars = @[@"拼", @"音"];
            for (NSInteger index = 0; index < (NSInteger)chars.count; index++) {
                CGFloat baseline = centerY + (index - (chars.count - 1) / 2.0) * lineHeight + YYIBaselineForCenter(prefixFont, 0);
                YYIDrawText(ctx, chars[index], centerX, baseline, YYITextAlignmentCenter, prefixFont, [accent colorWithAlphaComponent:alpha], 0);
            }
        } else {
            CGFloat comboStart = elapsed >= 1380.0 ? 1380.0 : 930.0;
            CGFloat comboAlpha = YYIProgress(elapsed, comboStart, 140.0);
            CGFloat alpha = prefixAppear * comboAlpha;
            UIFont *prefixFont = [UIFont systemFontOfSize:9.0];
            CGFloat rowStep = rowHeight + gap;
            for (NSInteger index = 0; index < (NSInteger)combos.count; index++) {
                CGFloat baseline = YYIBaselineForCenter(prefixFont, keyboardTop + index * rowStep + rowHeight / 2.0);
                YYIDrawText(ctx, combos[index], centerX, baseline, YYITextAlignmentCenter, prefixFont, [accent colorWithAlphaComponent:alpha], prefixWidth - 6.0);
            }
        }
    }

    NSArray<NSString *> *labels = @[@"HP", @"Sh", @"Zh", @"B", @"oXv", @"MS", @"L", @"D", @"Y", @"WZ", @"JK", @"NR", @"Ch", @"Q~", @"G", @"FC", @"T"];
    UIFont *keyFont = [UIFont systemFontOfSize:9.5];
    NSInteger index = 0;
    for (NSInteger rowIndex = 0; rowIndex < 3; rowIndex++) {
        NSInteger count = rowIndex < 2 ? 6 : 5;
        CGFloat top = keyboardTop + rowIndex * (rowHeight + gap);
        for (NSInteger colIndex = 0; colIndex < count; colIndex++) {
            CGFloat left = keysLeft + colIndex * (keyWidth + keyGap);
            BOOL pressed = (index == 0 && elapsed >= 800.0 && elapsed <= 1120.0) ||
                (index == 1 && elapsed >= 1250.0 && elapsed <= 1570.0);
            CGFloat scale = pressed ? 0.94 : 1.0;
            CGFloat cx = left + keyWidth / 2.0;
            CGFloat cy = top + rowHeight / 2.0;
            CGFloat halfW = keyWidth / 2.0 * scale;
            CGFloat halfH = rowHeight / 2.0 * scale;
            YYIFillRoundedRect(ctx, CGRectMake(cx - halfW, cy - halfH, halfW * 2.0, halfH * 2.0), 5.0, pressed ? accent : cardColor);
            NSString *label = index < (NSInteger)labels.count ? labels[index] : @"";
            YYIDrawText(ctx, label, cx, YYIBaselineForCenter(keyFont, cy), YYITextAlignmentCenter, keyFont, pressed ? [UIColor whiteColor] : titleColor, keyWidth - 3.0);
            index++;
        }
    }

    UIFont *captionFont = [UIFont systemFontOfSize:10.5];
    CGFloat captionBaseline = height - padding;
    NSString *caption = self.leftPrefix ? @"显示左侧拼音选择栏" : @"隐藏左侧拼音选择栏";
    YYIDrawText(ctx, caption, padding, captionBaseline, YYITextAlignmentLeft, captionFont, labelColor, innerWidth);
}

@end
