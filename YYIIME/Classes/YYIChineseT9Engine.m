//
//  YYIChineseT9Engine.m
//  librime
//
//

#import "YYIChineseT9Engine.h"
#import "YYIRime.h"
#import "YYIRimeContext.h"

// 与 Android 保持一致：九键向引擎发送 T9 分组对应的大写代表字母，而不是数字键
static NSString *const kYYIT9DigitKeys = @"23456789";
static NSString *const kYYIT9RimeKeys = @"ADGJMPTW";

static NSString *YYIT9RimeKeyForDigit(NSString *digit) {
    NSUInteger index = [kYYIT9DigitKeys rangeOfString:digit].location;
    if (index == NSNotFound) {
        return nil;
    }
    return [kYYIT9RimeKeys substringWithRange:NSMakeRange(index, 1)];
}

@interface YYIChineseT9Engine () <YYIRimeDelegate> {
    YYIRime *_rime;
}

@end

@implementation YYIChineseT9Engine
- (instancetype)init {
    self = [super init];
    if (self) {
        _rime = [[YYIRime alloc] initWithSchema:YYIRimeSchemaNinePinyin];
        _rime.delegate = self;
    }
    return self;
}

- (void)inputKeyWithKeyString:(NSString *)keyString {

    if (keyString.length == 0) {
        return;
    }

    NSString *rimeKey = YYIT9RimeKeyForDigit(keyString);
    [_rime inputKeyWithKeyCode:[(rimeKey ?: keyString) characterAtIndex:0]];
}

/// 选候选拼音：行号就是引擎返回列表里的位置，越界由引擎自己判
- (void)selectPinyinAtIndex:(NSInteger)index {
    [_rime selectPinyinAtIndex:index];
}

- (BOOL)separateWord {
    return [_rime inputKeyWithKeyCode:'\''];
}

- (BOOL)selectCandidateAtIndex:(size_t)index {
    return [_rime selectCandidateAtIndex:index];
}

- (BOOL)isUserDictCandidateAtIndex:(size_t)index {
    return [_rime isUserDictCandidateAtIndex:index];
}

- (BOOL)deleteUserDictCandidateAtIndex:(size_t)index {
    return [_rime deleteUserDictCandidateAtIndex:index];
}

- (BOOL)backspace {
    return [_rime backspace];
}

- (void)reset {
    [_rime reset];
}

- (NSArray *)candidateListFromIndex:(NSInteger)index {
    return [_rime candidateListFromIndex:index];
}

- (NSArray *)associateListForWord:(NSString *)word fromIndex:(int)index {
    return [_rime associateListForWord:word fromIndex:index];
}

#pragma mark - delegate
- (void)didFetchResult:(YYIRimeContext *)rimeContext candidateWords:(NSArray<NSString *> *)candidateWords onScreenText:(NSString *)onScreenText {

    NSString *confirmingPinyin;
    if (rimeContext.composition.preeditedText.length > 0) {
        confirmingPinyin = [NSString stringWithFormat:@"%@%@", [rimeContext.composition.preeditedText substringToIndex:rimeContext.composition.selectionStart], rimeContext.composition.formatPreeditedText];
    }

    // 选词上屏后不再展示候选拼音，否则展示引擎给出的候选拼音
    NSArray<NSString *> *pinyins = onScreenText.length > 0 ? @[] : [_rime pinyinCandidates];

    // 结尾分词符的去留由引擎给的编码串自己决定，见 -[YYIRime formatPreedit:candidateComment:]
    NSRange range = NSMakeRange(0, 0);
    if (rimeContext.composition.preeditedText.length > 0) {
        NSError *error;
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"[A-Z]([A-Z '])+" options:NSRegularExpressionCaseInsensitive error:&error];
        NSArray<NSTextCheckingResult *> *result = [regex matchesInString:rimeContext.composition.preeditedText options:0 range:NSMakeRange(0, rimeContext.composition.preeditedText.length)];
        if (result.count > 0) {
            range = result.firstObject.range;
        }
    }

    [self.delegate didFetchResult:rimeContext candidateWords:candidateWords pinyinWords:pinyins underLineRange:range confirmingText:confirmingPinyin ?: @"" onScreenText:onScreenText];
}

#pragma mark - setter && getter
- (void)setShowAssociateWords:(BOOL)showAssociateWords {
    _showAssociateWords = showAssociateWords;
    _rime.showAssociateWords = showAssociateWords;
}

- (void)setShowEmoji:(BOOL)showEmoji {
    _showEmoji = showEmoji;
    _rime.showEmoji = showEmoji;
}

- (void)setTraditionalInput:(BOOL)traditionalInput {
    _traditionalInput = traditionalInput;
    _rime.traditionalInput = traditionalInput;
}

- (void)setCnEnInput:(BOOL)cnEnInput {
    _cnEnInput = cnEnInput;
    _rime.cnEnInput = cnEnInput;
}

- (void)setDatePredict:(BOOL)datePredict {
    _datePredict = datePredict;
    _rime.datePredict = datePredict;
}

@end
