//
//  YYICandidateWordsView.h
//  YYIKeyboard
//
//

#import "YYIXibView.h"
#import "YYICandidateWordsDelegate.h"



@interface YYICandidateWordsView : YYIXibView
@property (nonatomic, weak) id<YYICandidateWordsDelegate>delegate;
@property (nonatomic, copy) NSArray<NSString *> *words;
@property (nonatomic, copy) NSArray<NSString *> *pinyin;
/// 展开面板是否显示左侧拼音列（乱序17关闭显示拼音时为 NO）
@property (nonatomic, assign) BOOL showPinyin;
/// 是否是联想词
@property (nonatomic, assign) BOOL isThink;
/// 左手单手贴左时把右侧按钮组移到开头
- (void)setButtonContainerAtStart:(BOOL)atStart;

@end





