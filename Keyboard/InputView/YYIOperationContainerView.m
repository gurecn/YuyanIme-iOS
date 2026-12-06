//
//  YYIOperationContainerView.m
//  Keyboard
//
//

#import "YYIOperationContainerView.h"

@implementation YYIOperationContainerView



- (void)setViewController:(YYIOperationViewController *)viewController {
    if (_viewController == viewController) {
        return;
    }
    self.hidden = viewController == nil;
    [_viewController.view removeFromSuperview];
    _viewController = viewController;
    if (viewController.view != nil) {
        [self addSubview:_viewController.view];
        _viewController.view.translatesAutoresizingMaskIntoConstraints = NO;
        [_viewController.view.leftAnchor constraintEqualToAnchor:self.leftAnchor].active = YES;
        [_viewController.view.bottomAnchor constraintEqualToAnchor:self.bottomAnchor].active = YES;
        [_viewController.view.topAnchor constraintEqualToAnchor:self.topAnchor].active = YES;
        [_viewController.view.rightAnchor constraintEqualToAnchor:self.rightAnchor].active = YES;
    }

}

@end
