//
//  YYIKeyboardLayoutSettingVC.m
//  Keyboard
//
//

#import "YYIKeyboardLayoutSettingVC.h"
#import "YYIKeyboardLocalStorage.h"

@interface YYIKeyboardLayoutSettingVC ()
@property (weak, nonatomic) IBOutlet UIImageView *nineZhImageView;
@property (weak, nonatomic) IBOutlet UIImageView *fullZhImageView;

@end

@implementation YYIKeyboardLayoutSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    YYIDefaultKeyboardType type = [YYIKeyboardLocalStorage share].keyboardType;
    _nineZhImageView.image = [UIImage imageNamed:type == YYIDefaultKeyboardTypeNineZh ? @"yyi_kb_nine_zh_s" : @"yyi_kb_nine_zh"];
    _fullZhImageView.image = [UIImage imageNamed:type == YYIDefaultKeyboardTypeFullZh ? @"yyi_kb_full_zh_s" : @"yyi_kb_full_zh"];

}

- (CGFloat)topOffset {
    return kTopTipbarHeight;
}

- (IBAction)selectNineZh {
    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationToNineZh];
    [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeNineZh;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
    });
}

- (IBAction)selectFullZh {
    
    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationToFullZh];
    [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeFullZh;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
    });
}

- (IBAction)shouldBack {
    // 左上角返回统一回到输入键盘，不再退回设置面板
    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
}

@end


