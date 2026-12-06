//
//  YYIPasteboardCell.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>



@interface YYIPasteboardCell : UITableViewCell
@property (weak, nonatomic) IBOutlet UILabel *contentLabel;
@property (weak, nonatomic) IBOutlet UIImageView *checkImageView;
@property (nonatomic, assign) BOOL isEditing;
@end


