//
//  YYIRime.m
//  Pods
//
//

#import "YYIRime.h"
#include "rime_api.h"
#include "rime_api_deprecated.h"
#include "yuyanime_ios.h"
#import "YYIRimeContext.h"

#ifdef DEBUG
#define YYILog(fmt, ...) NSLog((@"【YYIRime】 " fmt), ## __VA_ARGS__)
#else
#define YYILog(...)

#endif
/// 目录解析和授权被拒在现场只能靠日志定位，Release 也要留下
#define YYIFieldLog(fmt, ...) NSLog((@"【YYIRime】 " fmt), ## __VA_ARGS__)

static NSInteger kMaxCandidateListCount = 30;

/// 调用引擎的缓冲区接口，容量不足时按返回的所需大小重试
typedef int (^YYIBufferFill)(char *buffer, int capacity);

static NSString *YYIStringFromBuffer(YYIBufferFill fill) {
    int capacity = 1024;
    char *buffer = calloc(capacity, 1);
    if (!buffer) {
        return @"";
    }
    int result = fill(buffer, capacity);
    if (result < 0) {
        capacity = -result;
        char *grown = calloc(capacity, 1);
        if (grown) {
            free(buffer);
            buffer = grown;
            fill(buffer, capacity);
        }
    }
    NSString *text = [NSString stringWithUTF8String:buffer];
    free(buffer);
    return text ?: @"";
}

static NSString * const kDistributionName = @"Rime";
static NSString * const kDistributionCodeName = @"yuyan";
static NSString * const kDistributionVersion = @"1.11.2";
/// 算式扫描的文本窗口：算式顶到窗口左边界时扩大四倍重取
static const NSInteger kExpressionInitialWindow = 64;
static const NSInteger kExpressionMaxWindow = 4096;
/// 候选页宽：与 Android 一致，每次按键前固定成 100，否则走 schema 默认值只剩几个词
static const int kRimePageSize = 100;
/// yuyan_translator 的候选注释是 "yuyan:<编码>"，不是拼音，要跳过；
/// 字典补全用户词时是 "~<剩余编码>"，留着由格式化判断要不要对齐
static NSString *YYISpellingComment(const char *comment) {
    if (comment == NULL) {
        return nil;
    }
    NSString *text = [NSString stringWithUTF8String:comment];
    return [text hasPrefix:@"yuyan:"] ? nil : text;
}
static const unsigned char vUTF8codeUnitNum[256] = { // Lookup table for code unit count of a UTF-8 byte
    // 1-byte: 0xxxxxxx
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,

    // Trailing: 10xxxxxx
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,

    // 2-byte leading: 110xxxxx
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,

    // 3-byte leading: 1110xxxx
    // 4-byte leading: 11110xxx
    // Invalid: 11111xxx
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0
};

@interface YYIRime (){
    YYIRimeSchema _schema;
    NSString *_schemaName;
    NSArray *_associateWords;
    RimeAssociateListIterator _associateListIterator;
}

/// 目录由调用方给定，这两个只是没给时的兜底
+ (NSString *)shareDataPath;
+ (NSString *)userDataPath;

@end




static void (^YYIDeployHandler)(YYIRimeDeployStatus deployStatus);
static RimeSessionId kSessionID;
static BOOL kSetupSucceeded;
static BOOL kRimeInitialized;

void YYIRimeNotificationHandler(void *context_object, RimeSessionId session_id, const char *message_type, const char *message_value) {
    YYILog(@"YYIRimeNotificationHandler : %s -> %s", message_type, message_value);

    if (!strcmp(message_type, "deploy")) {     // Deployment state change
        if (YYIDeployHandler) {
            if (!strcmp(message_value, "start")) {
                YYILog(@"YYIRimeNotificationHandler:【start】");
                YYIDeployHandler(YYIRimeDeployStart);
            } else if (!strcmp(message_value, "success")) {
                YYILog(@"YYIRimeNotificationHandler:【success】");
                YYIDeployHandler(YYIRimeDeploySuccess);
            } else if (!strcmp(message_value, "failure")) {
                YYILog(@"YYIRimeNotificationHandler:【failure】");
                YYIDeployHandler(YYIRimeDeployFailure);
            }

        }
    }

}

@implementation YYIRime

+ (BOOL)setupRimeWithShareDataPath:(NSString *)shareDataPath userDataPath:(NSString *)userDataPath {
    NSFileManager *fileManager = [NSFileManager defaultManager];

    if (shareDataPath.length == 0 || ![fileManager fileExistsAtPath:shareDataPath]) {
        shareDataPath = [self shareDataPath];
    }
    NSString *userData = userDataPath.length > 0 ? userDataPath : [self userDataPath];
    [self prepareUserDataAtPath:userData];
    YYIFieldLog(@"shared: %@ / user: %@", shareDataPath, userData);

    RIME_STRUCT(RimeTraits, rimeTraits);
    rimeTraits.shared_data_dir = [shareDataPath UTF8String];
    rimeTraits.user_data_dir = [userData UTF8String];
    rimeTraits.distribution_name = [kDistributionName UTF8String];
    rimeTraits.distribution_code_name = [kDistributionCodeName UTF8String];
    rimeTraits.distribution_version = [kDistributionVersion UTF8String];

    RimeSetNotificationHandler(YYIRimeNotificationHandler, (__bridge void *)self);

    kSetupSucceeded = YYIRimeSetup(&rimeTraits);
    if (!kSetupSucceeded) {
        YYIFieldLog(@"rime setup rejected");
    }
    return kSetupSucceeded;
}

+ (void)cleanupRime {
    RimeCleanupAllSessions();
    RimeFinalize();
    YYIDeployHandler = NULL;
    kSetupSucceeded = NO;
    kRimeInitialized = NO;
    kSessionID = 0;
}

+ (void)flushUserData {
    if (kSetupSucceeded && kSessionID && RimeFindSession(kSessionID)) {
        RimeDestroySession(kSessionID);
    }
    kSessionID = 0;
}

+ (NSString *)shareDataPath {
    return [[[NSBundle mainBundle] bundlePath] stringByAppendingString:@"/RimeResource"];
}

/// 词库是只读产物，留在 bundle 里当 prebuilt_data_dir（${shared_data_dir}/build）直接加载，
/// user_data_dir 只需要建出来给引擎写用户词，两个 yaml 缺了才补
+ (void)prepareUserDataAtPath:(NSString *)path {
    if (path.length == 0) {
        return;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:path withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *sourceDataPath = [[[NSBundle mainBundle] bundlePath] stringByAppendingString:@"/UserData"];
    for (NSString *name in @[@"user.yaml", @"installation.yaml"]) {
        NSString *targetPath = [path stringByAppendingPathComponent:name];
        if (![fm fileExistsAtPath:targetPath]) {
            [fm copyItemAtPath:[sourceDataPath stringByAppendingPathComponent:name] toPath:targetPath error:nil];
        }
    }
}

+ (NSString *)userDataPath {
    NSString *path = [NSHomeDirectory() stringByAppendingString:@"/Documents/UserData"];
    [self prepareUserDataAtPath:path];
    return path;
}

+ (BOOL)createSession {
    if (!kSetupSucceeded) {
        return NO;
    }
    if (!RimeFindSession(kSessionID)) {
        if (!kRimeInitialized) {
            RimeFinalize();
            RimeInitialize(NULL);
            kRimeInitialized = YES;
        }
        kSessionID = RimeCreateSession();
        if (!kSessionID) { // If still failed to create Rime session, do not handle this event.
            kRimeInitialized = NO;
            YYILog(@"failed to create Rime session");
            return NO;
        }
    }
    return YES;
}

- (instancetype)initWithSchema:(YYIRimeSchema)schema {
    if (self = [super init]) {
        _schema = schema;
        // 取 schema switches 里的 reset 值：所有实例共用 kSessionID，
        // 没接设置页的实例（英文键盘）不能把引擎默认行为改成关闭
        _cnEnInput = YES;
        _datePredict = YES;
        switch (_schema) {
            case YYIRimeSchemaFullPinyin:
                _schemaName = @"pinyin";
                break;
            case YYIRimeSchemaNinePinyin:
                _schemaName = @"t9_pinyin";
                break;
            case YYIRimeSchemaEnglish:
                _schemaName = @"english";
                break;
            case YYIRimeSchemaDoublePinyinNatural:
                _schemaName = @"double_pinyin_natural";
                break;
            case YYIRimeSchemaDoublePinyinFlypy:
                _schemaName = @"double_pinyin_flypy";
                break;
            case YYIRimeSchemaDoublePinyinAbc:
                _schemaName = @"double_pinyin_abc";
                break;
            case YYIRimeSchemaDoublePinyinMspy:
                _schemaName = @"double_pinyin_mspy";
                break;
            case YYIRimeSchemaDoublePinyinSogou:
                _schemaName = @"double_pinyin_sogou";
                break;
            case YYIRimeSchemaDoublePinyinZiguang:
                _schemaName = @"double_pinyin_ziguang";
                break;
            case YYIRimeSchemaDoublePinyinLs17:
                _schemaName = @"double_pinyin_ls17";
                break;
            case YYIRimeSchemaStroke:
                _schemaName = @"stroke";
                break;
            default:
                break;
        }
    }
    return self;
}

- (BOOL)inputKeyWithKeyCode:(int)keyCode {
    return [self inputKeyWithKeyCode:keyCode shouldUpdate:YES];
}

- (BOOL)inputKeyWithKeyCode:(int)keyCode shouldUpdate:(BOOL)shouldUpdate {
    if (![self setupRime]) {
        return NO;
    }
    BOOL success = RimeProcessKey(kSessionID, keyCode, 0) == True;
    if (success && shouldUpdate) {
        [self fetchResult];
    }
    return success;
}

- (BOOL)setupRime {
    if (![YYIRime createSession]) {
        return NO;
    }
    // 候选页宽和 Android 一样固定 100，否则走 schema 默认值只剩几个词
    rime_get_api()->set_page_size(kSessionID, kRimePageSize);
    char schema_id[40] = {0};
    RimeGetCurrentSchema(kSessionID, schema_id, sizeof(schema_id));
    NSString *currentSchemaName = [NSString stringWithCString:schema_id encoding:NSUTF8StringEncoding];

    if (![currentSchemaName isEqualToString:_schemaName]) {
        if (!RimeSelectSchema(kSessionID, [_schemaName UTF8String])) {
            return NO;
        }
    }

    [self applyOption:"emoji" value:_showEmoji];
    [self applyOption:"traditionalization" value:_traditionalInput];
    [self applyOption:"extended_charset" value:_extendedCharset];
    [self applyOption:"echo" value:_cnEnInput];
    [self applyOption:"yuyan_date" value:_datePredict];

    return YES;

}

- (void)applyOption:(const char *)option value:(BOOL)value {
    if (!RimeFindSession(kSessionID)) {
        return;
    }
    if (RimeGetOption(kSessionID, option) != value) {
        RimeSetOption(kSessionID, option, value);
    }
}

- (BOOL)separateWord {
    NSString *input = [[NSString alloc] initWithCString:rime_get_api()->get_input(kSessionID) encoding:NSUTF8StringEncoding];
    if ([input hasSuffix:@"\'"]) {
        [self fetchResult];
        return NO;
    }
    return [self inputKeyWithKeyCode:'\''];
}

- (NSArray<NSString *> *)pinyinCandidates {
    RimeApi *api = rime_get_api();
    if (!api || !api->yuyan_pinyin_candidates) {
        return @[];
    }
    NSString *joined = YYIStringFromBuffer(^int(char *buffer, int capacity) {
        return api->yuyan_pinyin_candidates(kSessionID, buffer, capacity);
    });
    if (joined.length == 0) {
        return @[];
    }
    return [joined componentsSeparatedByString:@"\n"];
}

- (BOOL)selectPinyinAtIndex:(NSInteger)index {
    if (![self setupRime]) {
        return NO;
    }
    RimeApi *api = rime_get_api();
    if (!api || !api->yuyan_select_pinyin) {
        return NO;
    }
    BOOL success = api->yuyan_select_pinyin(kSessionID, (int)index) == True;
    [self fetchResult];
    return success;
}

- (BOOL)selectCandidateAtIndex:(size_t)index {
    BOOL success = rime_get_api()->select_candidate(kSessionID, index);
    if (success) {
        [self fetchResult:_showAssociateWords];
    } else {
        return [self selectedAssociateAtIndex:(int)index];
    }
    return success;
}

- (BOOL)isUserDictCandidateAtIndex:(size_t)index {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->yuyan_is_user_dict_candidate) {
        return NO;
    }
    return api->yuyan_is_user_dict_candidate(kSessionID, index) == True;
}

- (BOOL)deleteUserDictCandidateAtIndex:(size_t)index {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->delete_candidate) {
        return NO;
    }
    // Memory::OnDeleteEntry 依据“当前高亮候选”删除，先把目标候选高亮再删除
    if (api->highlight_candidate) {
        api->highlight_candidate(kSessionID, index);
    }
    BOOL success = api->delete_candidate(kSessionID, index) == True;
    [self fetchResult];
    return success;
}

- (NSArray *)associateListForWord:(NSString *)word fromIndex:(int)index {
    if (!word) {
        return nil;
    }
    if (word.length > 5) {
        word = [word substringWithRange:NSMakeRange(word.length - 5, 5)];
    }

    [self clearAssociate];

    bool res = RimeAssociateListFromIndex(kSessionID, [word UTF8String], &_associateListIterator, index);
    if (res == false) {
        return nil;
    }
    NSMutableArray *associates = [NSMutableArray new];
    NSString *s = nil;
    while (RimeAssoicateListNext(&_associateListIterator)) {
        if (_associateListIterator.index > index + kMaxCandidateListCount) {
            break;
        }
        s = [NSString stringWithUTF8String:_associateListIterator.associate.text];
        [associates addObject:s];
    }
    _associateWords = associates;
    return associates;
}

- (void)clearAssociate {
    RimeAssoicateListEnd(&_associateListIterator);
}

/// 删除/退格
- (BOOL)backspace {
    BOOL handled = [self inputKeyWithKeyCode:0xff08 shouldUpdate:NO];
    // 引擎可能只弹掉一个假分词符、输入串没变，返回值不足以决定要不要刷新界面
    [self fetchResult];
    return handled;
}

+ (NSArray<NSString *> *)expressionCandidatesForText:(NSString *)text {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->yuyan_expression_candidates || text.length == 0) {
        return @[];
    }
    NSInteger window = kExpressionInitialWindow;
    while (window > 0) {
        NSString *tail = text;
        if (text.length > window) {
            // 按字符边界截尾，别把代理对切开
            NSRange boundary = [text rangeOfComposedCharacterSequenceAtIndex:text.length - window];
            tail = [text substringFromIndex:boundary.location];
        }
        __block int status = 0;
        NSString *joined = YYIStringFromBuffer(^int(char *buffer, int capacity) {
            status = api->yuyan_expression_candidates([tail UTF8String], (int)window, buffer, capacity);
            return status;
        });
        if (status != 2) {
            return status == 1 && joined.length > 0 ? [joined componentsSeparatedByString:@"\n"] : @[];
        }
        window = window >= kExpressionMaxWindow ? 0 : window * 4;
    }
    return @[];
}

+ (NSString *)phraseText {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->yuyan_phrase_list) {
        return @"";
    }
    return YYIStringFromBuffer(^int(char *buffer, int capacity) {
        return api->yuyan_phrase_list(buffer, capacity);
    });
}

// 排序与编码补齐都在引擎里，上层只负责搬运；keep 固定 NO，重复内容由引擎覆盖
+ (BOOL)addPhraseWithCodes:(NSString *)codes content:(NSString *)content {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->yuyan_phrase_add || codes.length == 0 || content.length == 0) {
        return NO;
    }
    return api->yuyan_phrase_add(codes.UTF8String, content.UTF8String, False) == True;
}

+ (BOOL)removePhraseWithContent:(NSString *)content {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->yuyan_phrase_remove || content.length == 0) {
        return NO;
    }
    return api->yuyan_phrase_remove(content.UTF8String) == True;
}

+ (NSString *)phraseCodeForContent:(NSString *)content {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->yuyan_phrase_code || content.length == 0) {
        return @"";
    }
    return YYIStringFromBuffer(^int(char *buffer, int capacity) {
        return api->yuyan_phrase_code(content.UTF8String, buffer, capacity);
    });
}

+ (void)setPrivacyMode:(BOOL)enabled {
    RimeApi *api = rime_get_api();
    if (api && api->yuyan_set_privacy_mode) {
        api->yuyan_set_privacy_mode(enabled ? True : False);
    }
}

+ (BOOL)clearPhrases {
    RimeApi *api = rime_get_api();
    if (!kSetupSucceeded || !api || !api->yuyan_phrase_clear) {
        return NO;
    }
    return api->yuyan_phrase_clear() == True;
}

/// 重置
- (void)reset {
    RimeClearComposition(kSessionID);
    [self clearAssociate];
    [self fetchResult];
}

/// 候选词 / 输入串 / 上屏文本的大小写变换
- (NSString *)candidateCaseText:(NSString *)text {
    if (text.length == 0 || _schema != YYIRimeSchemaEnglish) {
        return text;
    }
    for (NSUInteger i = 0; i < text.length; i++) {
        if ([text characterAtIndex:i] > 0x7F) {
            return text;
        }
    }
    NSString *lower = [text lowercaseString];
    switch (_charCase) {
        case YYIRimeCharCaseUpper:
            return [lower uppercaseString];
        case YYIRimeCharCaseCapitalize: {
            if (lower.length == 0) {
                return lower;
            }
            NSString *head = [[lower substringToIndex:1] uppercaseString];
            return [head stringByAppendingString:[lower substringFromIndex:1]];
        }
        case YYIRimeCharCaseLower:
        default:
            return lower;
    }
}

- (void)fetchResult {
    [self fetchResult:NO];
}

- (void)fetchResult:(BOOL)isSelectedCandidate {
    /// 引擎回调的结果
    ///  candidateWords 候选词/联想词
    ///  pinyinWords 九键状态下会有多个拼音选择
    ///  confirmingPinyin 引擎已确认的拼音
    ///  onScreenText 选择完成后最后的结果

    YYIRimeContext *context = [self contextForSession:kSessionID];

    NSArray *candidateWords = [self candidateListFromIndex:0];
    NSString *onScreenText;
    RIME_STRUCT(RimeCommit, commit);
    if (RimeGetCommit(kSessionID, &commit)) {
        if (commit.text != NULL) {
            onScreenText = [self candidateCaseText:[NSString stringWithUTF8String:commit.text]];
        }
        RimeFreeCommit(&commit);
    }
    if (isSelectedCandidate && onScreenText.length > 0) {
        NSString *keyword = onScreenText;
        [self.delegate didFetchResult:context candidateWords:[self associateListForWord:keyword fromIndex:0] onScreenText:onScreenText];
    } else {
        _associateWords = nil;
        [self.delegate didFetchResult:context candidateWords:candidateWords onScreenText:onScreenText];
    }
}

- (NSArray *)candidateListFromIndex:(NSInteger)index {
    if (!RimeFindSession(kSessionID)) {
        return nil;
    }
    RimeCandidateListIterator ite;

    bool res = RimeCandidateListFromIndex(kSessionID, &ite, (int)index);
    if (res == false) {
        return nil;
    }
    NSMutableArray *candidates = [NSMutableArray new];

    NSString *s = nil;
    while (RimeCandidateListNext(&ite)) {
        if (ite.index > index + kMaxCandidateListCount) {
            break;
        }
        s = [self candidateCaseText:[NSString stringWithUTF8String:ite.candidate.text]];
        [candidates addObject:s];
    }

    RimeCandidateListEnd(&ite);

    return candidates;
}

- (BOOL)selectedAssociateAtIndex:(int)index {
    if (index >= 0 && index < _associateWords.count) {
        // 选择联想词
        RimeSelectAssociateWord(kSessionID, &_associateListIterator, (int)index);
        NSString *associateWord = _associateWords[index];
        if (associateWord.length > 0) {
            NSString *keyword = associateWord;
            [self associateListForWord:keyword fromIndex:0];
        }

        [self.delegate didFetchResult:nil candidateWords:_associateWords onScreenText:associateWord];
        return YES;
    }
    return NO;
}

- (YYIRimeContext *)contextForSession:(RimeSessionId)sessiodId {
    //RIME的结构体转成OC对象
    YYIRimeContext *xCtx;
    RIME_STRUCT(RimeContext, ctx);
    if (RimeGetContext(sessiodId, &ctx)) {
        xCtx = [[YYIRimeContext alloc] init];
        const char *input = rime_get_api()->get_input(sessiodId);
        if (input != NULL) {
            xCtx.input = [self candidateCaseText:[[NSString alloc] initWithCString:input encoding:NSUTF8StringEncoding]];
        }

        YYIRimeComposition *xComp = [[YYIRimeComposition alloc] init];
        [xCtx setComposition:xComp];

        [xComp setSelectionStart:[self stringPosFromUTF8Pos:ctx.composition.sel_start string:ctx.composition.preedit]];
        if (ctx.composition.preedit) {
            [xComp setPreeditedText:[NSString stringWithUTF8String:ctx.composition.preedit]];
        } else {
            [xComp setPreeditedText:@""];
        }
        // 与 Android 一致：取候选列表里第一个非 yuyan: 注释，高亮项不优先
        NSString *candidateComment;
        for (int i = 0; i < ctx.menu.num_candidates && candidateComment == nil; i++) {
            candidateComment = YYISpellingComment(ctx.menu.candidates[i].comment);
        }

        xComp.formatPreeditedText = [self formatPreedit:[xCtx.composition.preeditedText substringFromIndex:xCtx.composition.selectionStart] candidateComment:candidateComment];
        RimeFreeContext(&ctx);
    }
    return xCtx;
}

/// 九键的预编辑串是大写编码加 ' 分隔（如 ADG'JM），按候选注释逐段换成拼音，
/// 每段只保留到实际按键数；分段与回退规则逐条对齐 Android T9PinYinUtils.getT9Composition
- (NSString *)formatPreedit:(NSString *)preeditedText candidateComment:(NSString *)candidateComment {

    if (preeditedText.length == 0) {
        return preeditedText;
    }
    // 没有注释，或注释是字典补全的 "~<剩余编码>"，直接显示按键串
    if (candidateComment.length == 0 || [candidateComment hasPrefix:@"~"]) {
        return [preeditedText lowercaseString];
    }
    // 已经上屏的中文不是按键编码，Android 把它们挪到最前面，不参与分段
    NSMutableString *converted = [NSMutableString string];
    NSMutableString *codes = [NSMutableString string];
    for (NSUInteger i = 0; i < preeditedText.length; i++) {
        unichar unit = [preeditedText characterAtIndex:i];
        if (unit <= 0xFF) {
            [codes appendFormat:@"%C", unit];
        } else {
            [converted appendFormat:@"%C", unit];
        }
    }
    NSArray<NSString *> *codeParts = [codes componentsSeparatedByString:@"'"];
    NSMutableArray<NSString *> *pinyins = [[candidateComment componentsSeparatedByString:@"'"] mutableCopy];
    [pinyins removeObject:@""];
    // 段数对不上说明注释和按键串不是同一套切分，退回显示按键串
    if (pinyins.count != codeParts.count) {
        return [preeditedText lowercaseString];
    }
    NSMutableString *result = [converted mutableCopy];
    for (NSUInteger index = 0; index < pinyins.count; index++) {
        NSString *pinyin = pinyins[index];
        NSInteger length = MIN((NSInteger)pinyin.length, (NSInteger)codeParts[index].length);
        [result appendString:[pinyin substringToIndex:length]];
        [result appendString:@"'"];
    }
    // 按键串本身没有结尾分词符时，逐段补齐多出来的那个 ' 不显示
    if (![preeditedText hasSuffix:@"'"] && [result hasSuffix:@"'"]) {
        [result deleteCharactersInRange:NSMakeRange(result.length - 1, 1)];
    }

    return [result copy];
}

- (NSInteger)stringPosFromUTF8Pos:(int)vUTF8Pos string:(const char *)string {
    if (!string) {
        return 0;
    }
    const unsigned char *uString = (const unsigned char *)string;
    size_t len = strlen(string);
    if (vUTF8Pos >= len) {
        vUTF8Pos = (int)len - 1;
    }
    int pos = -1;
    for (int i = 0; i <= vUTF8Pos; ++ i) {
        pos += vUTF8codeUnitNum[uString[i]];
    }
    return pos;
}

#pragma mark - setter && getter
- (void)setShowEmoji:(BOOL)showEmoji {
    _showEmoji = showEmoji;
    [self applyOption:"emoji" value:_showEmoji];
}

- (void)setTraditionalInput:(BOOL)traditionalInput {
    _traditionalInput = traditionalInput;
    [self applyOption:"traditionalization" value:_traditionalInput];
}

- (void)setExtendedCharset:(BOOL)extendedCharset {
    _extendedCharset = extendedCharset;
    [self applyOption:"extended_charset" value:_extendedCharset];
}

- (void)setCnEnInput:(BOOL)cnEnInput {
    _cnEnInput = cnEnInput;
    [self applyOption:"echo" value:_cnEnInput];
}

- (void)setDatePredict:(BOOL)datePredict {
    _datePredict = datePredict;
    [self applyOption:"yuyan_date" value:_datePredict];
}

@end
