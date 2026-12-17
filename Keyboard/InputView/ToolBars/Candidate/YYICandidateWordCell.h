//
//  YYICandidateWordCell.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>



@interface YYICandidateWordCell : UICollectionViewCell
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;

/// 候选栏选中态背景（默认不显示）
- (void)setCandidateSelected:(BOOL)selected;
@end


