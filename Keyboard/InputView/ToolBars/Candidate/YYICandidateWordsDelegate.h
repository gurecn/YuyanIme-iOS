//
//  YYICandidateWordsDelegate.h
//  YYIKeyboard
//
//

#ifndef YYICandidateWordsDelegate_h
#define YYICandidateWordsDelegate_h


typedef NS_ENUM(NSUInteger,YYICandidateWordsAction) {
    YYICandidateWordsActionDel,
    YYICandidateWordsActionReset,
    YYICandidateWordsActionEncryptInputText,
};


@protocol YYICandidateWordsDelegate <NSObject>

- (void)candidateWordsView:(UIView *)candidateWordsView didSelectedAtIndex:(NSInteger)index;
- (void)candidateWordsView:(UIView *)candidateWordsView shouldExpand:(BOOL)shouldExpand;

/// 展开面板左栏选拼音，索引与引擎返回的候选拼音列表一致
- (void)candidateWordsView:(UIView *)candidateWordsView didSelectedPinyinAtIndex:(NSInteger)index;
- (void)candidateWordsView:(UIView *)candidateWordsView shouldDoAction:(YYICandidateWordsAction)action;


- (NSArray *)candidateWordsView:(UIView *)candidateWordsView loadMoreFromIndex:(NSInteger)index;

@optional
/// 长按候选词（用于删除用户词典中自动学习的词）
- (void)candidateWordsView:(UIView *)candidateWordsView didLongPressAtIndex:(NSInteger)index text:(NSString *)text;

/// 候选词区显示状态变化（候选词显示时隐藏工具栏，避免重叠）
- (void)candidateWordsView:(UIView *)candidateWordsView didChangeVisible:(BOOL)visible;

@end

#endif /* YYICandidateWordsDelegate_h */
