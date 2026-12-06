//
//  YYIPasteboardMonitor.m
//  Keyboard
//
//

#import "YYIPasteboardMonitor.h"
#import "UIPasteboard+Search.h"
#import "YYITimerManager.h"
#import "YYIKeyboardViewController.h"
#import "YYIPrivacyManager.h"
@interface YYIPasteboardMonitor ()
@property (nonatomic, copy) NSString *pasteString;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, strong) NSHashTable *delegates;

@end
static NSString *kYYIPasteboardMonitorTimer = @"YYIPasteboardMonitorTimer";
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
        __strong typeof(self) self = weakSelf;
        [self pasteboardChanged];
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

- (void)pasteboardChanged {
    if (self.delegates.count == 0) {
        return;
    }
    //释放不再前台的界面
    NSHashTable * table = [NSHashTable weakObjectsHashTable];
    for (YYIKeyboardViewController *delegate in self.delegates.objectEnumerator) {
        if (delegate.nextResponder == nil) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [delegate freeSubviews];
                [table addObject:delegate];
            });
        }
    }
    for (YYIKeyboardViewController *delegate in table.objectEnumerator) {
        if ([self.delegates containsObject:delegate]) {
            [self.delegates removeObject:delegate];
        }
    }
    [table removeAllObjects];

    // 无痕模式下完全不访问剪贴板，避免读取内容触发系统“允许粘贴”提示
    if ([YYIPrivacyManager isIncognito]) {
        self.pasteString = nil;
        return;
    }

    [[UIPasteboard generalPasteboard] checkPasteboardHasStrings:^(BOOL result) {
        if (!result) {
            return;
        }
        NSString *string = [UIPasteboard generalPasteboard].string;
        if (!string ||
            [self.pasteString isEqualToString:string]) {
            return;
        }
        self.pasteString = string;
        for (id<YYIPasteboardMonitorDelegate>delegate in self.delegates.objectEnumerator) {
            if ([delegate respondsToSelector:@selector(pasteboardDidChanged:)]) {
                if (((UIViewController *)delegate).view.window != nil) {
                    [delegate pasteboardDidChanged:string];
                }
            }
        }

    }];
}

@end
