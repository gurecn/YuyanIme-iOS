
#import "HUDManager.h"
#import "MBProgressHUD.h"

@implementation HUDManager

+ (void)showMessage:(NSString *)message inView:(UIView *)view{
    if (message.length == 0 || !view) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        MBProgressHUD *messageHUD = [[MBProgressHUD alloc] initWithView:view];
        messageHUD.mode = MBProgressHUDModeText;
        messageHUD.bezelView.style = MBProgressHUDBackgroundStyleSolidColor;
        messageHUD.bezelView.color = [UIColor blackColor];
        messageHUD.contentColor = [UIColor whiteColor];
        messageHUD.removeFromSuperViewOnHide = YES;
        [view addSubview:messageHUD];
        messageHUD.translatesAutoresizingMaskIntoConstraints = NO;
        NSLayoutConstraint *centerY = [NSLayoutConstraint constraintWithItem:messageHUD attribute:NSLayoutAttributeCenterY relatedBy:NSLayoutRelationEqual toItem:view attribute:NSLayoutAttributeCenterY multiplier:1.0 constant:0];
        NSLayoutConstraint *centerX = [NSLayoutConstraint constraintWithItem:messageHUD attribute:NSLayoutAttributeCenterX relatedBy:NSLayoutRelationEqual toItem:view attribute:NSLayoutAttributeCenterX multiplier:1.0 constant:0];
        NSLayoutConstraint *left = [NSLayoutConstraint constraintWithItem:messageHUD attribute:NSLayoutAttributeLeft relatedBy:NSLayoutRelationGreaterThanOrEqual toItem:view attribute:NSLayoutAttributeLeft multiplier:1.0 constant:16];
        NSLayoutConstraint *right = [NSLayoutConstraint constraintWithItem:messageHUD attribute:NSLayoutAttributeRight relatedBy:NSLayoutRelationGreaterThanOrEqual toItem:view attribute:NSLayoutAttributeRight multiplier:1.0 constant:-16];
        [view addConstraints:@[centerY,centerX,left,right]];

        if (message.length > 15) {
            messageHUD.detailsLabel.text = message;
            messageHUD.detailsLabel.font = messageHUD.label.font;
        } else {
            messageHUD.label.text = message;
        }

        [messageHUD showAnimated:YES];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, MAX(1 * NSEC_PER_SEC, (int64_t)(message.length * 0.1 * NSEC_PER_SEC))), dispatch_get_main_queue(), ^{
            [messageHUD hideAnimated:NO];
        });
    });
}

@end
