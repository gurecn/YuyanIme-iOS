//
//  YYITimerManager.h
//  GCD 封装的全局定时器，同名 timer 以最后一次 schedule 为准
//

#import <Foundation/Foundation.h>

@interface YYITimerManager : NSObject

+ (YYITimerManager *)sharedInstance;

/// 启动一个 timer，精度 0.0 秒；同名 timer 的旧任务会被替换
/// @param interval 执行的时间间隔
/// @param queue 执行队列，传 nil 走全局并发队列
/// @param repeats 是否循环调用
- (void)scheduledTimerWithName:(NSString *)timerName
                  timeInterval:(double)interval
                         queue:(dispatch_queue_t)queue
                       repeats:(BOOL)repeats
                        action:(dispatch_block_t)action;

/// 撤销某个 timer
- (void)cancelTimerWithName:(NSString *)timerName;

@end
