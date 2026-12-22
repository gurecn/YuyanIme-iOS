//
//  YYIKeyboardView.m
//  Keyboard
//
//

#import "YYIKeyboardView.h"
#import "YYIChineseNineKeyboardView.h"
#import "YYIChineseFullKeyboardView.h"
#import "YYIEnglishFullKeyboardView.h"
#import "YYINumKeyboardView.h"
#import "YYISymbolKeyboardView.h"

@implementation YYIKeyboardView
- (instancetype)init {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _keyboardBalloonShow = NO;
        _longPressTimeout = 400;
        _lx17WithLeftPrefix = YES;
    }
    return self;
}

- (void)setLongPressTimeout:(NSInteger)longPressTimeout {
    _longPressTimeout = MIN(MAX(longPressTimeout, 100), 700);
}

- (BOOL)showsCandidatePinyin {
    return YES;
}

+ (__kindof YYIKeyboardView *)keyboardView:(YYIKeyboardType)type needsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey {
    YYIKeyboardView *view;
    switch (type) {
        case YYIKeyboardTypeZh:
            view = [[YYIChineseFullKeyboardView alloc] init:needsInputModeSwitchKey];
            break;
        case YYIKeyboardTypeNineZh:
            view = [[YYIChineseNineKeyboardView alloc] init:needsInputModeSwitchKey];
            break;
        case YYIKeyboardTypeDoublePinyin:
            view = [[YYIChineseFullKeyboardView alloc] initDoublePinyin:needsInputModeSwitchKey];
            break;
        case YYIKeyboardTypeLx17:
            view = [[YYIChineseNineKeyboardView alloc] initWithKeyboardType:YYIKeyboardTypeLx17 needsInputModeSwitchKey:needsInputModeSwitchKey];
            break;
        case YYIKeyboardTypeStroke:
            view = [[YYIChineseNineKeyboardView alloc] initWithKeyboardType:YYIKeyboardTypeStroke needsInputModeSwitchKey:needsInputModeSwitchKey];
            break;
        case YYIKeyboardTypeEn:
            view = [[YYIEnglishFullKeyboardView alloc] init:NO];
            break;
        case YYIKeyboardTypeNum:
            view = [YYINumKeyboardView new];
            break;
        case YYIKeyboardTypeSymbol:
            view = [YYISymbolKeyboardView new];
            break;
        default:
            break;
    }
    
    return view;
}
- (void)selectCandidateAt:(NSInteger)index {
    // overwrite by child
}

- (void)reset {
    // overwrite by child
}
- (void)backDelete {
    // overwrite by child
}

- (void)selectedPinyinAtIndex:(NSInteger)index {
    // overwrite by child
}
- (NSArray *)loadMoreCandidateWordsFromIndex:(NSInteger)index {
    // overwrite by child
    
    return nil;
}

- (BOOL)isUserDictCandidateAtIndex:(NSInteger)index {
    // overwrite by child
    return NO;
}

- (BOOL)deleteUserDictCandidateAtIndex:(NSInteger)index {
    // overwrite by child
    return NO;
}

- (void)inputTextDidChange:(NSString *)keyword {
    // overwrite by child
}
@end


