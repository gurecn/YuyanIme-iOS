//
//  YYIPasteboardMonitor.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>


@protocol YYIPasteboardMonitorDelegate <NSObject>

- (void)pasteboardDidChanged:(NSString *)string;
@optional
/// 读取系统剪贴板完成；prompted 表示按读取耗时推断触发系统「允许粘贴」询问弹窗（读得慢）
- (void)pasteboardMonitorDidReadPasteboard:(BOOL)prompted;

@end

@interface YYIPasteboardMonitor : NSObject

-(void)addDelegate:(id<YYIPasteboardMonitorDelegate>)delegate;

+ (instancetype)share;
- (void)start;
- (void)stop;
- (void)reset;
/// 同步系统剪贴板（后台轮询与打开剪贴板面板时调用）；返回本次是否尝试读取系统剪贴板
- (BOOL)syncPasteboardIfNeeded;
/// 是否还有键盘真的在屏（视图已加载、挂在 window 上且所在场景处于前台活跃）；
/// controller 传自己要排除它，键盘收起时才能判断「本进程没别人在屏了」
- (BOOL)hasVisibleKeyboardExcluding:(id)controller;
@end

