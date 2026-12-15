//
//  YYISettingVC.m
//  YYIKeyboard
//
//

#import "YYISettingVC.h"
#import "YYISettingCell.h"
#import "UIColor+YYIColor.h"
#import "YYIInputSettingVC.h"
#import "YYIAboutUsVC.h"
#import "YYINavViewController.h"
#import "UIColor+YYIColorStandard.h"
#import "YYIKeyboardSetting.h"
#import "YYIOtherSettingVC.h"
#import "UIApplication+Navigation.h"

typedef NS_ENUM (NSUInteger, YYISettingType) {
    ///输入法设置
    YYISettingTypeInput,
    /// 键盘设置
    YYISettingTypeKeyboard,
    /// 其他
    YYISettingTypeOther,
    /// 关于
    YYISettingTypeAbout,
    
};

@interface YYISettingModel : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) YYISettingType type;
+ (YYISettingModel *)modelWithName:(NSString *)name type:(YYISettingType)type;
@end

@interface YYISettingVC ()<UITableViewDataSource, UITableViewDelegate> {
    NSArray <NSArray <YYISettingModel *> *> *_dataArray;
}
@property (nonatomic, assign) BOOL isPresent;
@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (nonatomic, copy) void(^complate)(void);
@property (nonatomic , strong) UIButton * rightButton;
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
    [self.navigationController.navigationBar setBarTintColor:[UIColor yyi_pageBackgroundColor]];
    _tableView.backgroundColor = [UIColor yyi_pageBackgroundColor];
    [_tableView registerNib:[UINib nibWithNibName:NSStringFromClass([YYISettingCell class]) bundle:[NSBundle mainBundle]] forCellReuseIdentifier:@"cell"];
    _tableView.rowHeight = 54;

    _dataArray = @[
        @[[YYISettingModel modelWithName:@"输入设置" type:YYISettingTypeInput],
          [YYISettingModel modelWithName:@"键盘设置" type:YYISettingTypeKeyboard],
        ],

        @[[YYISettingModel modelWithName:@"其他" type:YYISettingTypeOther],
          [YYISettingModel modelWithName:@"关于" type:YYISettingTypeAbout]],

    ];
    
    if (_isPresent) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage imageNamed:@"ic_menu_back"] style:UIBarButtonItemStylePlain target:self action:@selector(dismiss)];
    }

}

#pragma mark - Actions

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_tableView reloadData];
}

- (void)dismiss {
    [self.navigationController dismissViewControllerAnimated:NO completion:^{
        if (self.complate) {
            self.complate();
        }
    }];
   
}

#pragma mark - delegate
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    YYISettingModel *model = _dataArray[indexPath.section][indexPath.row];
    YYISettingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell" forIndexPath:indexPath];
    cell.titleLabel.text = model.name;
    return cell;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return _dataArray.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _dataArray[section].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 10;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [UIView new];
    view.backgroundColor = [UIColor yyi_pageBackgroundColor];
    return view;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    YYISettingModel *model = _dataArray[indexPath.section][indexPath.row];
    switch (model.type) {
        case YYISettingTypeInput:
            [self.navigationController pushViewController:[YYIInputSettingVC new] animated:YES];
            break;
            
        case YYISettingTypeAbout:
            [self.navigationController pushViewController:[YYIAboutUsVC new] animated:YES];
            break;
            
        case YYISettingTypeKeyboard:
            [self.navigationController pushViewController:[YYIKeyboardSetting new] animated:YES];
            break;
        case YYISettingTypeOther:
            [self.navigationController pushViewController:[YYIOtherSettingVC new] animated:YES];
            break;
        default:
            break;
    }
    
}

@end

@implementation YYISettingModel
+ (YYISettingModel *)modelWithName:(NSString *)name type:(YYISettingType)type {
    YYISettingModel *model = [YYISettingModel new];
    model.name = name;
    model.type = type;
    return model;
}

@end
