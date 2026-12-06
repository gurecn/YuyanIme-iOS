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
@property (weak, nonatomic) IBOutlet UIImageView *fullEnImageView;

@end

@implementation YYIKeyboardLayoutSettingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    YYIDefaultKeyboardType type = [YYIKeyboardLocalStorage share].keyboardType;
    _nineZhImageView.image = [UIImage imageNamed:type == YYIDefaultKeyboardTypeNineZh ? @"yyi_kb_nine_zh_s" : @"yyi_kb_nine_zh"];
    _fullZhImageView.image = [UIImage imageNamed:type == YYIDefaultKeyboardTypeFullZh ? @"yyi_kb_full_zh_s" : @"yyi_kb_full_zh"];
    _fullEnImageView.image = [UIImage imageNamed:type == YYIDefaultKeyboardTypeFullEn ? @"yyi_kb_full_en_s" : @"yyi_kb_full_en"];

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

- (IBAction)selectFullEn {
    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationToFullEn];
    [YYIKeyboardLocalStorage share].keyboardType = YYIDefaultKeyboardTypeFullEn;
    
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationRemove];
    });
}

- (IBAction)shouldBack {

    [self.delegate operationView:self shouldDoAction:YYIKeyboardOperationSetting];

}

@end


