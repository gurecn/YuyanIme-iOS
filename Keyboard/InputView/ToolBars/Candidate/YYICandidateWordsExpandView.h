//
//  YYICandidateWordsExpandView.h
//  Keyboard
//
//

#import "YYIXibView.h"
#import "YYICandidateWordsDelegate.h"

@interface YYICandidateWordsExpandView : YYIXibView
+ (YYICandidateWordsExpandView *)showInView:(UIView *)view words:(NSArray<NSString *> *)words pinyins:(NSArray *)pinyins;
@property (nonatomic, weak) id<YYICandidateWordsDelegate>delegate;
@property (nonatomic, copy) NSArray<NSString *> *words;
@property (nonatomic, copy) NSArray<NSString *> *pinyins;

@end

