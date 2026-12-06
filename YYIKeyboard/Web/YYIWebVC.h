//
//  YYIWebVC.h
//  YYIKeyboard
//
//

#import <UIKit/UIKit.h>

@interface YYIWebVC : UIViewController
@property (nonatomic, strong) NSURL *url;
+ (UIViewController *)presentInViewController:(UIViewController *)viewController url:(NSURL *)url;

@end
