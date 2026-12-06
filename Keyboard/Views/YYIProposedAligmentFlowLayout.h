//
//  YYIProposedAligmentFlowLayout.h
//  Keyboard
//

#import <UIKit/UIKit.h>

/// 松手后吸附到可视区最靠前的那条，并把吸附结果留给翻页按钮
@interface YYIProposedAligmentFlowLayout : UICollectionViewFlowLayout
@property (nonatomic, assign) CGPoint proposedContentOffset;
@end
