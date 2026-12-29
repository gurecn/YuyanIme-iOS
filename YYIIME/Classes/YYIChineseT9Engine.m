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
    YYIRimeSchema _schema;
    BOOL _rawPreedit;
}

@end

/// 笔画 schema 的编码字母转成形似笔画，与 schema 的 preedit_format 保持一致
static NSString *YYIStrokeDisplayText(NSString *preedit) {
    if (preedit.length == 0) {
        return preedit;
    }
    NSMutableString *display = [NSMutableString string];
    NSString *glyphs = @"⼀⼁⼃⼂⼄*";
    NSString *codes = @"HSPNZX";
    for (NSUInteger index = 0; index < preedit.length; index++) {
        unichar unit = [preedit characterAtIndex:index];
        NSUInteger position = [codes rangeOfString:[NSString stringWithFormat:@"%C", (unichar)toupper(unit)]].location;
        if (position != NSNotFound) {
            [display appendString:[glyphs substringWithRange:NSMakeRange(position, 1)]];
        } else {
            [display appendFormat:@"%C", unit];
        }
    }
    return display;
}

@implementation YYIChineseT9Engine
- (instancetype)init {
    return [self initWithSchema:YYIRimeSchemaNinePinyin rawPreedit:NO];
}

- (instancetype)initWithSchema:(YYIRimeSchema)schema rawPreedit:(BOOL)rawPreedit {
    self = [super init];
    if (self) {
        _schema = schema;
        _rawPreedit = rawPreedit;
        _rime = [[YYIRime alloc] initWithSchema:schema];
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
    NSRange range = NSMakeRange(0, 0);
    if (_rawPreedit) {
        // 笔画/乱序17 的预编辑就是输入串，笔画再转成形似笔画
        NSString *preedit = rimeContext.composition.preeditedText;
        confirmingPinyin = _schema == YYIRimeSchemaStroke ? YYIStrokeDisplayText(preedit) : preedit;
        range = NSMakeRange(0, preedit.length);
    } else {
        if (rimeContext.composition.preeditedText.length > 0) {
            confirmingPinyin = [NSString stringWithFormat:@"%@%@", [rimeContext.composition.preeditedText substringToIndex:rimeContext.composition.selectionStart], rimeContext.composition.formatPreeditedText];
        }

        // 结尾分词符的去留由引擎给的编码串自己决定，见 -[YYIRime formatPreedit:candidateComment:]
        if (rimeContext.composition.preeditedText.length > 0) {
            NSError *error;
            NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"[A-Z]([A-Z '])+" options:NSRegularExpressionCaseInsensitive error:&error];
            NSArray<NSTextCheckingResult *> *result = [regex matchesInString:rimeContext.composition.preeditedText options:0 range:NSMakeRange(0, rimeContext.composition.preeditedText.length)];
            if (result.count > 0) {
                range = result.firstObject.range;
            }
        }
    }

    // 选词上屏后不再展示候选拼音，否则展示引擎给出的候选拼音
    NSArray<NSString *> *pinyins = onScreenText.length > 0 ? @[] : [_rime pinyinCandidates];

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

- (void)setExtendedCharset:(BOOL)extendedCharset {
    _extendedCharset = extendedCharset;
    _rime.extendedCharset = extendedCharset;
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
