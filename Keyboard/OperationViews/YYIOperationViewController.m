//
//  YYIKeyboardOperationView.m
//  Keyboard
//
//

#import "YYIOperationViewController.h"
#import "YYIPasteboardViewController.h"
#import "YYIKeyboardSettingViewController.h"
#import "YYIShortcutPhraseViewController.h"
#import "YYIEmojiViewController.h"
#import "YYIKeyboardLayoutSettingVC.h"
#import "YYIInputView.h"
#import "UIScrollView+YYIScrollEdgeEffect.h"

@implementation YYIOperationViewController


+ (__kindof YYIOperationViewController *)viewControllerWithOperation:(YYIKeyboardOperation)operation {
    YYIOperationViewController *viewController;
    switch (operation) {
        case YYIKeyboardOperationClipboard:
            viewController = [YYIPasteboardViewController new];
            break;
        case YYIKeyboardOperationSetting:
            viewController = [YYIKeyboardSettingViewController new];
            break;
        case YYIKeyboardOperationShortcutPhrase:
            viewController = [YYIShortcutPhraseViewController new];
            break;
        case YYIKeyboardOperationEmoji:
            viewController = [YYIEmojiViewController new];
            break;
        case YYIKeyboardOperationSelectKeyboardLayout:
            viewController = [YYIKeyboardLayoutSettingVC new];
            break;
        default:
            break;
    }
    viewController.operation = operation;
    
    return viewController;
}

#pragma mark - 自托管输入

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.view yyi_disableTopScrollEdgeEffectsRecursively];
}

- (BOOL)isLocalTextEditing {
    return NO;
}

- (void)insertLocalText:(NSString *)text {
}

- (void)deleteLocalText {
}

- (void)submitLocalText {
}

- (void)updateComposingText:(NSString *)text {
}

#pragma mark - layout

- (void)setNeedsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey {
    _needsInputModeSwitchKey = needsInputModeSwitchKey;
    self.maxHeight = CGRectGetHeight([UIScreen mainScreen].bounds) - (_needsInputModeSwitchKey ? 0 : 75);
}

- (CGFloat)topOffset {
    CGFloat keyboardHeight = kKeyboardHeight;
    if ([self.hostView isKindOfClass:[YYIInputView class]]) {
        keyboardHeight = [(YYIInputView *)self.hostView currentKeyboardHeight];
    }
    return self.isFullScreen ? -(self.maxHeight - kTopTipbarHeight - kToolBarHeight - keyboardHeight) :  kTopTipbarHeight + kToolBarHeight;
}
@end
