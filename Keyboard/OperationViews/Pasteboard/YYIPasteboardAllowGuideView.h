//
//  YYIPasteboardAllowGuideView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>

@interface YYIPasteboardAllowGuideView : UIView

/// 检测到新复制内容且推断系统弹过「允许粘贴」询问时调用
+ (void)handlePasteboardCopyInView:(UIView *)hostView settingsHandler:(void (^)(void))settingsHandler;
/// 读取瞬间返回（已开启「始终允许」或未触发系统弹窗）时调用：重置循环计数并收起可能残留的引导
+ (void)handleSilentPasteboardReadInView:(UIView *)hostView;

@end
