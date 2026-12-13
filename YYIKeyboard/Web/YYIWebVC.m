//
//  YYIWebVC.m
//  YYIKeyboard
//
//

#import "YYIWebVC.h"
#import "YYINavViewController.h"
#import <WebKit/WebKit.h>

@interface YYIWebVC ()
@property (weak, nonatomic) IBOutlet WKWebView *webView;
@property (weak, nonatomic) IBOutlet UIProgressView *progressView;
@end

@implementation YYIWebVC

+ (UIViewController *)presentInViewController:(UIViewController *)viewController url:(NSURL *)url {
    YYIWebVC *vc = [YYIWebVC new];
    vc.url = url;
    YYINavViewController *nav = [[YYINavViewController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [viewController presentViewController:nav animated:YES completion:nil];
    return nav;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:_url];
    [_webView loadRequest:request];
    [_webView addObserver:self forKeyPath:@"title" options:NSKeyValueObservingOptionNew context:nil];
    [_webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:nil];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage imageNamed:@"ic_menu_close"] style:UIBarButtonItemStylePlain target:self action:@selector(dismiss)];
   
}

- (void)dealloc {
    if (_webView) {
        [_webView removeObserver:self forKeyPath:@"title"];
        [_webView removeObserver:self forKeyPath:@"estimatedProgress"];
    }
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey, id> *)change context:(void *)context {
    if ([keyPath isEqualToString:@"title"]) {
        if (object == _webView) {
            self.title = _webView.title;
        } else {
            [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        }
    } else if ([keyPath isEqualToString:@"estimatedProgress"]) {
        self.progressView.progress = self.webView.estimatedProgress;
        self.progressView.hidden = self.progressView.progress >= 1.0;
        
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];

    }
}

- (void)dismiss {
    [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}
@end


