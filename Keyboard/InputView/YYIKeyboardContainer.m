//
//  YYIKeyboardContainer.m
//  Keyboard
//
//

#import "YYIKeyboardContainer.h"

@implementation YYIKeyboardContainer
- (void)layoutSubviews {
    [super layoutSubviews];
    _keyboardView.frame = self.bounds;
}

- (void)setKeyboardView:(YYIKeyboardView *)keyboardView {
    if (_keyboardView == keyboardView) {
        return;
    }
    [_keyboardView removeFromSuperview];
    _keyboardView = keyboardView;
    [self addSubview:_keyboardView];
}

@end
