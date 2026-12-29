//
//  YYIRime.h
//  Pods
//
//

#import <Foundation/Foundation.h>
@class YYIRimeContext;

/// TODO: 导入自定义词库
///
@protocol YYIRimeDelegate <NSObject>

/// 引擎回调的结果
/// @param candidateWords 候选词/联想词
/// @param onScreenText 选择完成后最后的结果
- (void)didFetchResult:(YYIRimeContext *)rimeContext
        candidateWords:(NSArray <NSString *> *)candidateWords
          onScreenText:(NSString *)onScreenText;


@end


typedef NS_ENUM (NSInteger, YYIRimeSchema) {
    YYIRimeSchemaFullPinyin,
    YYIRimeSchemaNinePinyin,
    YYIRimeSchemaEnglish,
    YYIRimeSchemaDoublePinyinNatural,
    YYIRimeSchemaDoublePinyinFlypy,
    YYIRimeSchemaDoublePinyinAbc,
    YYIRimeSchemaDoublePinyinMspy,
    YYIRimeSchemaDoublePinyinSogou,
    YYIRimeSchemaDoublePinyinZiguang,
    YYIRimeSchemaDoublePinyinLs17,
    YYIRimeSchemaStroke,
};

typedef NS_ENUM (NSInteger, YYIRimeDeployStatus) {
    YYIRimeDeployStart,
    YYIRimeDeploySuccess,
    YYIRimeDeployFailure,
};

/// 英文大小写：控制候选词 / 预输入 / 上屏文本的字母大小写（仅 english 方案生效
typedef NS_ENUM (NSInteger, YYIRimeCharCase) {
    YYIRimeCharCaseLower = 0,      // 小写（默认）
    YYIRimeCharCaseCapitalize = 1, // 首字母大写（单击 Shift）
    YYIRimeCharCaseUpper = 2,      // 全大写（双击 Shift 锁定）
};


@interface YYIRime : NSObject

@property (nonatomic, weak) id<YYIRimeDelegate>delegate;

/// 英文候选 / 预输入 / 上屏文本的大小写，默认 YYIRimeCharCaseLower
@property (nonatomic, assign) YYIRimeCharCase charCase;

@property (nonatomic, assign) BOOL showAssociateWords;

@property (nonatomic, assign) BOOL showEmoji;

@property (nonatomic, assign) BOOL traditionalInput;

/// 生僻字（扩展区汉字，默认关闭）
@property (nonatomic, assign) BOOL extendedCharset;

@property (nonatomic, assign) BOOL cnEnInput;

@property (nonatomic, assign) BOOL datePredict;

/// 启动服务

+ (BOOL)setupRimeWithShareDataPath:(NSString *)shareDataPath userDataPath:(NSString *)userDataPath;

+ (BOOL)createSession;
+ (void)cleanupRime;

/// 销毁当前会话，把用户词内存事务刷入 .userdb 并关闭 leveldb；下次输入会按需重建会话
+ (void)flushUserData;

- (instancetype)initWithSchema:(YYIRimeSchema)schema;



/// 输入键码
/// @param keyCode 键码
- (BOOL)inputKeyWithKeyCode:(int)keyCode;
- (BOOL)inputKeyWithKeyCode:(int)keyCode shouldUpdate:(BOOL)needUpdate;

/// 分词，送入分隔符
- (BOOL)separateWord;

/// 候选拼音列表
- (NSArray<NSString *> *)pinyinCandidates;

/// 选择候选拼音，索引与 pinyinCandidates 的顺序一致
/// @param index 候选拼音索引
- (BOOL)selectPinyinAtIndex:(NSInteger)index;

/// 选择候选词
/// @param index 候选词索引
- (BOOL)selectCandidateAtIndex:(size_t)index;
- (NSArray *)candidateListFromIndex:(NSInteger)index;

/// 判断候选词是否来自用户词典（仅这类词允许删除，系统词库词返回 NO）
/// @param index 候选词索引
- (BOOL)isUserDictCandidateAtIndex:(size_t)index;

/// 删除用户词典中的候选词（系统词库词在引擎侧不会生效），成功后自动刷新候选
/// @param index 候选词索引
- (BOOL)deleteUserDictCandidateAtIndex:(size_t)index;


/// 获取联想词
/// @param word 联想关键词
/// @param index 开始位置
- (NSArray *)associateListForWord:(NSString *)word fromIndex:(int)index;



/// 清理联想词
- (void)clearAssociate;

/// 删除/退格
- (BOOL)backspace;

/// 扫描光标前文本尾部的算式并求值，结果形如 =12 / ≈12 / =12%
/// 数字面板的按键不进引擎，算式候选得单独查
+ (NSArray<NSString *> *)expressionCandidatesForText:(NSString *)text;

/// 常用语引擎原语（原样搬运 C API），业务层请经由 YYIPhraseStore 门面。
/// 常用语：数据由引擎存在 user_data_dir/yuyan_phrases.txt，绑定层只搬运文本，
/// 返回的是引擎自己的 TSV（codes<TAB>keep<TAB>updated_at<TAB>content）
+ (NSString *)phraseText;

/// 新增或覆盖一条常用语：codes 用逗号分隔多套编码，content 为空则忽略
+ (BOOL)addPhraseWithCodes:(NSString *)codes content:(NSString *)content;

/// 按内容前四个汉字派生默认快捷码（拼音首字母，跳过非汉字），不落盘，供保存前预览；无汉字返回空串
+ (NSString *)phraseCodeForContent:(NSString *)content;

+ (BOOL)removePhraseWithContent:(NSString *)content;

/// 下发隐私开关：YES 时引擎停止学习用户词（轻/无痕档），不要求引擎已启动
+ (void)setPrivacyMode:(BOOL)enabled;

/// 清空常用语：内存缓存与 user_data_dir 文件一起重置，需引擎已 setup 且 license 有效
+ (BOOL)clearPhrases;

/// 重置
- (void)reset;

/// 重新读取当前上下文与提交结果并回调，不写入按键；用于宿主状态（如 Shift 大小写）变化后刷新候选
- (void)fetchResult;
@end
