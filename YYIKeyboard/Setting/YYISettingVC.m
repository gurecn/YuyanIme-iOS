//
//  YYISettingVC.m
//  YYIKeyboard
//
//

#import "YYISettingVC.h"
#import "YYIInputSettingVC.h"
#import "YYIAboutUsVC.h"
#import "YYINavViewController.h"
#import "YYIKeyboardSetting.h"
#import "YYIKeyboardFeedbackSettingVC.h"
#import "YYIOtherSettingVC.h"
#import "UIApplication+Navigation.h"

@interface YYISettingVC ()
@property (nonatomic, assign) BOOL isPresent;
@property (nonatomic, copy) void(^complate)(void);
@end

@implementation YYISettingVC

+ (UIViewController *)foceShow:(void(^)(void))complete {

    UIViewController *rootViewController = [UIApplication keyWindow].rootViewController;
    UIViewController *viewController = [self settingVC:complete];
    
    if (rootViewController.presentedViewController) {
        [rootViewController.presentedViewController dismissViewControllerAnimated:NO completion:^{
            [rootViewController presentViewController:viewController animated:NO completion:nil];
        }];
    } else {
        [rootViewController presentViewController:viewController animated:NO completion:nil];
    }
    return viewController;
}
+ (UIViewController *)settingVC:(void(^)(void))complete {
    YYISettingVC *vc = [[YYISettingVC alloc] init];
    vc.complate = complete;
    vc.isPresent = YES;
    YYINavViewController *nav = [[YYINavViewController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    return nav;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"设置";
    
    if (_isPresent) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage imageNamed:@"ic_menu_back"] style:UIBarButtonItemStylePlain target:self action:@selector(dismiss)];
    }

    [self addSectionTitle:@"输入"];
    UIStackView *inputCard = [self addCard];
    [self addRow:[self navRowWithTitle:@"输入设置" onTap:^{
        [self.navigationController pushViewController:[YYIInputSettingVC new] animated:YES];
    }] toCard:inputCard];

    [self addSectionTitle:@"键盘"];
    UIStackView *keyboardCard = [self addCard];
    [self addRow:[self navRowWithTitle:@"键盘设置" onTap:^{
        [self.navigationController pushViewController:[YYIKeyboardSetting new] animated:YES];
    }] toCard:keyboardCard];
    [self addRow:[self navRowWithTitle:@"按键效果" onTap:^{
        [self.navigationController pushViewController:[YYIKeyboardFeedbackSettingVC new] animated:YES];
    }] toCard:keyboardCard];

    [self addSectionTitle:@"通用"];
    UIStackView *generalCard = [self addCard];
    [self addRow:[self navRowWithTitle:@"其他" onTap:^{
        [self.navigationController pushViewController:[YYIOtherSettingVC new] animated:YES];
    }] toCard:generalCard];

    [self addSectionTitle:@"关于"];
    UIStackView *aboutCard = [self addCard];
    [self addRow:[self navRowWithTitle:@"关于" onTap:^{
        [self.navigationController pushViewController:[YYIAboutUsVC new] animated:YES];
    }] toCard:aboutCard];
}

- (YYINavRowView *)navRowWithTitle:(NSString *)title onTap:(void (^)(void))onTap {
    return [[YYINavRowView alloc] initWithTitle:title
                                       subtitle:nil
                                          value:nil
                                   showsChevron:YES
                                          onTap:onTap];
}

#pragma mark - Actions

- (void)dismiss {
    [self.navigationController dismissViewControllerAnimated:NO completion:^{
        if (self.complate) {
            self.complate();
        }
    }];
   
}

@end
