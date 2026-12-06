//
//  YYITimerManager.m
//  GCD 封装的全局定时器，同名 timer 以最后一次 schedule 为准

#import "YYITimerManager.h"

@interface YYITimerManager ()

@property (nonatomic, strong) NSMutableDictionary *timerContainer;          //计时容器

@end

@implementation YYITimerManager

+ (YYITimerManager *)sharedInstance {
    static YYITimerManager *_gcdTimerManager = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        _gcdTimerManager = [[YYITimerManager alloc] init];
    });

    return _gcdTimerManager;
}

#pragma mark - Public Method
- (void)scheduledTimerWithName:(NSString *)timerName
                  timeInterval:(double)interval
                         queue:(dispatch_queue_t)queue
                       repeats:(BOOL)repeats
                        action:(dispatch_block_t)action {
    if (nil == timerName)
        return;

    if (nil == queue)
        queue = dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0);

    dispatch_source_t timer = [self.timerContainer objectForKey:timerName];
    if (!timer) {
        timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
        dispatch_resume(timer);
        [self.timerContainer setObject:timer forKey:timerName];
    }

    /* timer精度为0.0秒 */
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, interval * NSEC_PER_SEC), interval * NSEC_PER_SEC, 0.0 * NSEC_PER_SEC);

    __weak typeof(self)weakSelf = self;

    /* 移除之前的action */
    dispatch_source_set_event_handler(timer, ^{
        if (!repeats) {
            [weakSelf cancelTimerWithName:timerName];
        }

        action();
    });
}

- (void)cancelTimerWithName:(NSString *)timerName {
    if (!timerName) {
        return;
    }
    dispatch_source_t timer = [self.timerContainer objectForKey:timerName];

    if (!timer) {
        return;
    }

    [self.timerContainer removeObjectForKey:timerName];
    dispatch_source_cancel(timer);
}

#pragma mark - getter
- (NSMutableDictionary *)timerContainer {
    if (!_timerContainer) {
        _timerContainer = [[NSMutableDictionary alloc] init];
    }
    return _timerContainer;
}

@end
