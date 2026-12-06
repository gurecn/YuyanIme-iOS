//
//  YYISwitchSettingCell.h
//  YYIKeyboard
//
//

#import <UIKit/UIKit.h>

@interface YYISwitchSettingCell : UITableViewCell
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;
@property (weak, nonatomic) IBOutlet UISwitch *switchButton;
@property (nonatomic, copy) void(^switchButtonValueChanged)(BOOL isOn,UITableViewCell *cell);
@end


