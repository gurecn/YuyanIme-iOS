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
/// 是否是联想词
@property (nonatomic, assign) BOOL isThink;

@end





