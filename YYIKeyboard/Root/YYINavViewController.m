//

#import "YYINavViewController.h"
#import "UIColor+YYIColor.h"
#import <objc/runtime.h>

@interface YYIPlaceholderBar : UIView
@property (nonatomic, strong) UIColor *barTintColor;
@end

@implementation YYIPlaceholderBar
- (void)setBarTintColor:(UIColor *)barTintColor {
    _barTintColor = barTintColor;
    self.backgroundColor = barTintColor;
}

@end


@interface UIViewController (YYINav)
@property (nonatomic, strong) YYIPlaceholderBar *yyi_bar;

- (void)showNavBarIfNeed;

@end

@interface UINavigationBar (YYINav)
@property (nonatomic, assign) BOOL isShouldHook;
@property (nonatomic, weak) UINavigationController *navigationController;
@end


@implementation YYINavViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor yyi_pageBackgroundColor];
    self.navigationBar.isShouldHook = YES;

    // 透明导航栏
    self.navigationBar.shadowImage = [UIImage new];
    self.navigationBar.translucent = YES;
    self.navigationBar.barTintColor = [UIColor clearColor];
    [self.navigationBar setBackgroundImage:[UIImage new] forBarMetrics:UIBarMetricsDefault];

    self.navigationBar.navigationController = self;
    
    if ([self respondsToSelector:@selector(interactivePopGestureRecognizer)]) {
        self.interactivePopGestureRecognizer.delegate = self;
    }
}

- (void)pushViewController:(UIViewController *)viewController animated:(BOOL)animated {
    viewController.hidesBottomBarWhenPushed = self.viewControllers.count > 0;
    if (self.viewControllers.count > 0) {
        UIImage *backImage = [[UIImage imageNamed:@"ic_menu_back"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        viewController.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:backImage style:UIBarButtonItemStylePlain target:self action:@selector(back)];
    }
    [super pushViewController:viewController animated:animated];
}

- (void)back {
    [self popViewControllerAnimated:YES];
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (self.childViewControllers.count == 1) {
        return NO;
    }
    return YES;
}

- (void)setNavigationBarHidden:(BOOL)navigationBarHidden {
    [super setNavigationBarHidden:navigationBarHidden];
    [[self topViewController] showNavBarIfNeed];
}

- (void)setNavigationBarHidden:(BOOL)hidden animated:(BOOL)animated {
    [super setNavigationBarHidden:hidden animated:animated];
    [[self topViewController] showNavBarIfNeed];
}

@end

@implementation UINavigationBar (YYINav)
void YYINavSwizzleInstanceMethod(Class cls, SEL originalSelector, SEL swizzledSelector){
    Method originalMethod = class_getInstanceMethod(cls, originalSelector);
    Method swizzledMethod = class_getInstanceMethod(cls, swizzledSelector);

    BOOL didAddMethod =
        class_addMethod(cls,
            originalSelector,
            method_getImplementation(swizzledMethod),
            method_getTypeEncoding(swizzledMethod));

    if (didAddMethod) {
        class_replaceMethod(cls,
            swizzledSelector,
            method_getImplementation(originalMethod),
            method_getTypeEncoding(originalMethod));
    } else {
        method_exchangeImplementations(originalMethod, swizzledMethod);
    }
}

+ (void)load {
    YYINavSwizzleInstanceMethod([self class],
        @selector(setBarTintColor:),
        @selector(yyi_setBarTintColor:));

    YYINavSwizzleInstanceMethod([self class],
        @selector(setBackgroundImage:forBarMetrics:),
        @selector(yyi_setBackgroundImage:forBarMetrics:));

    YYINavSwizzleInstanceMethod([self class],
        @selector(setShadowImage:),
        @selector(yyi_setShadowImage:));

    YYINavSwizzleInstanceMethod([self class],
        @selector(setTranslucent:),
        @selector(yyi_setTranslucent:));

    YYINavSwizzleInstanceMethod([self class],
        @selector(setHidden:),
        @selector(yyi_setHidden:));

}

- (void)yyi_setBarTintColor:(UIColor *)barTintColor {
    if (self.isShouldHook) {
        [self yyi_setBarTintColor:[UIColor clearColor]];
        self.navigationController.topViewController.yyi_bar.barTintColor = barTintColor;
        [self.navigationController setNeedsStatusBarAppearanceUpdate];
    } else {
        if (@available(ios 15,*)) {
            UINavigationBarAppearance * appearance = [[UINavigationBarAppearance alloc]init];
            appearance.backgroundColor = barTintColor;
            appearance.shadowImage = [[UIImage alloc]init];
            appearance.shadowColor = nil;
            self.standardAppearance = appearance;
            self.scrollEdgeAppearance = appearance;
        }
        [self yyi_setBarTintColor:barTintColor];
    }
}

- (void)yyi_setBackgroundImage:(UIImage *)backgroundImage forBarMetrics:(UIBarMetrics)barMetrics {
    if (self.isShouldHook) {
        [self yyi_setBackgroundImage:[UIImage new] forBarMetrics:barMetrics];

        if (backgroundImage) {
            UIColor *color = [[UIColor alloc] initWithPatternImage:backgroundImage];
            self.navigationController.topViewController.yyi_bar.barTintColor = color;
            [self.navigationController setNeedsStatusBarAppearanceUpdate];
        }

    } else {
        [self yyi_setBackgroundImage:backgroundImage forBarMetrics:barMetrics];
    }
}

- (void)yyi_setShadowImage:(UIImage *)shadowImage {
    if (self.isShouldHook) {
        [self yyi_setShadowImage:[UIImage new]];
    } else {
        [self yyi_setShadowImage:shadowImage];
    }
}

- (void)yyi_setTranslucent:(BOOL)translucent {
    if (self.isShouldHook) {
        [self yyi_setTranslucent:YES];
    } else {
        [self yyi_setTranslucent:translucent];
    }
}

- (void)yyi_setHidden:(BOOL)hidden {
    [self yyi_setHidden:hidden];
    if (self.isShouldHook) {
        [self.navigationController.topViewController showNavBarIfNeed];
    }
}

- (void)setIsShouldHook:(BOOL)isShouldHook {
    objc_setAssociatedObject(self, @selector(isShouldHook), @(isShouldHook), OBJC_ASSOCIATION_ASSIGN);
}

- (BOOL)isShouldHook {
    id shoudleHook = objc_getAssociatedObject(self, _cmd);
    if (!shoudleHook) {
        return NO;
    }
    return [shoudleHook boolValue];
}

- (void)setNavigationController:(UINavigationController *)navigationController {
    objc_setAssociatedObject(self, @selector(navigationController), navigationController, OBJC_ASSOCIATION_ASSIGN);
}

- (UINavigationController *)navigationController {
    return objc_getAssociatedObject(self, _cmd);
}

@end

@implementation UIViewController (YYINav)
+ (void)load {
    YYINavSwizzleInstanceMethod([self class], @selector(viewWillAppear:), @selector(yyi_viewWillAppear:));
    YYINavSwizzleInstanceMethod([self class], @selector(viewDidLoad), @selector(yyi_viewDidLoad));

    YYINavSwizzleInstanceMethod([self class], @selector(viewDidLayoutSubviews), @selector(yyi_viewDidLayoutSubviews));
}

- (void)yyi_viewDidLoad {
    [self yyi_viewDidLoad];
    if ([self.navigationController isKindOfClass:[YYINavViewController class]]) {
        YYIPlaceholderBar *bar = [[YYIPlaceholderBar alloc] init];
        [self.view addSubview:bar];
        [self setYyi_bar:bar];
        self.yyi_bar = bar;
    }
}

- (void)yyi_viewWillAppear:(BOOL)animated {
    [self yyi_viewWillAppear:animated];
    if ([self.navigationController isKindOfClass:[YYINavViewController class]]) {
        [self.navigationController setNavigationBarHidden:self.yyi_bar.hidden animated:animated];
    }
}

- (void)yyi_viewDidLayoutSubviews {
    [self yyi_viewDidLayoutSubviews];
    CGRect rect = [self.view convertRect:self.navigationController.navigationBar.frame toView:self.view];
    self.yyi_bar.frame = CGRectMake(0, 0, CGRectGetWidth(rect), CGRectGetMaxY(rect));
}

- (void)showNavBarIfNeed {
    self.yyi_bar.hidden = self.navigationController.navigationBarHidden || self.navigationController.navigationBar.isHidden;
}

- (YYIPlaceholderBar *)yyi_bar {
    return objc_getAssociatedObject(self, _cmd);
}

- (void)setYyi_bar:(YYIPlaceholderBar *)yyi_bar {
    objc_setAssociatedObject(self, @selector(yyi_bar), yyi_bar, OBJC_ASSOCIATION_RETAIN);
}

@end



