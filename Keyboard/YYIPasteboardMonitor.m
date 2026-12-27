//
//  YYIPasteboardMonitor.m
//  Keyboard
//
//

#import "YYIPasteboardMonitor.h"
#import <UIKit/UIKit.h>
#import "YYITimerManager.h"
#import "YYIKeyboardViewController.h"
#import "YYIPrivacyManager.h"
#import "YYILocalStorageManager.h"
@interface YYIPasteboardMonitor ()
@property (nonatomic, copy) NSString *pasteString;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, strong) NSHashTable *delegates;

@end
static NSString *kYYIPasteboardMonitorTimer = @"YYIPasteboardMonitorTimer";
static NSString *kYYIPasteboardLastSyncedChangeCountKey = @"YYIPasteboardLastSyncedChangeCount";
@implementation YYIPasteboardMonitor

static YYIPasteboardMonitor *pasteboardMonitor;
+ (instancetype)share {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        pasteboardMonitor = [[YYIPasteboardMonitor alloc] init];
        pasteboardMonitor.delegates = [NSHashTable weakObjectsHashTable];
    });
    return pasteboardMonitor;
}

- (void)addDelegate:(id<YYIPasteboardMonitorDelegate>)delegate {
    [self.delegates addObject:delegate];
}

#pragma mark - Actions
- (void)start {
    __weak typeof(self)weakSelf = self;
    [[YYITimerManager sharedInstance] scheduledTimerWithName:kYYIPasteboardMonitorTimer timeInterval:0.5 queue:nil repeats:YES action:^{
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(self) self = weakSelf;
            if (!self) return;
            [self cleanupDetachedDelegates];
            // 键盘不在屏或锁屏/退后台时不读：扩展不可见时剪贴板服务拒绝访问，
            // 每 tick 只会刷一条 PBErrorDomain Code=10，读不到任何内容
            if (![self hasVisibleKeyboardExcluding:nil]) {
                return;
            }
            [self syncPasteboardIfNeeded];
        });
    }];
}

- (void)dealloc {
    [self stop];
}

- (void)stop {
    [[YYITimerManager sharedInstance] cancelTimerWithName:kYYIPasteboardMonitorTimer];
}

- (void)reset {
    _pasteString = nil;
}

- (void)cleanupDetachedDelegates {
    if (self.delegates.count == 0) {
        return;
    }
    //释放不再前台的界面
    NSMutableArray *detached = [NSMutableArray array];
    for (YYIKeyboardViewController *delegate in self.delegates.objectEnumerator) {
        if (delegate.nextResponder == nil) {
            [detached addObject:delegate];
        }
    }
    if (detached.count == 0) {
        return;
    }
    // 摘除必须同步做完：原本塞进 dispatch_async 再遍历新表，表永远为空，delegate 从未被移除，
    // 「有没有键盘在屏」的判据会一直看到已离开的旧 controller；freeSubviews 留在异步块里
    for (YYIKeyboardViewController *delegate in detached) {
        [self.delegates removeObject:delegate];
        dispatch_async(dispatch_get_main_queue(), ^{
            [delegate freeSubviews];
        });
    }
}

- (BOOL)hasVisibleKeyboardExcluding:(id)controller {
    for (id<YYIPasteboardMonitorDelegate> delegate in self.delegates.objectEnumerator) {
        if (delegate == controller || ![delegate isKindOfClass:[UIViewController class]]) {
            continue;
        }
        UIViewController *viewController = (UIViewController *)delegate;
        if (!viewController.isViewLoaded) {
            continue;
        }
        UIWindow *window = viewController.view.window;
        if (!window) {
            continue;
        }
        UIWindowScene *scene = window.windowScene;
        if (scene && scene.activationState != UISceneActivationStateForegroundActive) {
            // 锁屏 / 退后台 / 场景失活期间剪贴板服务不可用
            continue;
        }
        return YES;
    }
    return NO;
}

- (BOOL)syncPasteboardIfNeeded {
    // 后台轮询与打开剪贴板面板时都会调用；用户开启系统设置「从其他 App 粘贴 → 允许」后读取不再弹窗。
    // 未开启「允许完全访问」时不收录剪贴板；无痕模式下完全不访问剪贴板。
    if (![[YYILocalStorageManager share] hasFullAccess]) {
        self.pasteString = nil;
        return NO;
    }
    if ([YYIPrivacyManager isIncognito]) {
        self.pasteString = nil;
        return NO;
    }

    UIPasteboard *pasteboard = [UIPasteboard generalPasteboard];
    NSInteger changeCount = pasteboard.changeCount;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults integerForKey:kYYIPasteboardLastSyncedChangeCountKey] == changeCount) {
        return NO;
    }
    // 先记录 changeCount：即使用户拒绝本次读取，同一内容也不再重复触发系统提示
    [defaults setInteger:changeCount forKey:kYYIPasteboardLastSyncedChangeCountKey];

    // 系统设置为「允许」时读取瞬间返回；为「询问」时会阻塞等待用户点击系统弹窗，耗时会明显变长
    CFAbsoluteTime readStart = CFAbsoluteTimeGetCurrent();
    NSString *string = pasteboard.string;
    BOOL prompted = (CFAbsoluteTimeGetCurrent() - readStart) >= 0.3;
    for (id<YYIPasteboardMonitorDelegate> delegate in self.delegates.objectEnumerator) {
        if ([delegate respondsToSelector:@selector(pasteboardMonitorDidReadPasteboard:)]) {
            [delegate pasteboardMonitorDidReadPasteboard:prompted];
        }
    }
    if (string.length == 0 ||
        [self.pasteString isEqualToString:string]) {
        return YES;
    }
    self.pasteString = string;
    for (id<YYIPasteboardMonitorDelegate>delegate in self.delegates.objectEnumerator) {
        if ([delegate respondsToSelector:@selector(pasteboardDidChanged:)]) {
            if (((UIViewController *)delegate).view.window != nil) {
                [delegate pasteboardDidChanged:string];
            }
        }
    }
    return YES;
}

@end
