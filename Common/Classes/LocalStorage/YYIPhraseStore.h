//
//  YYIPhraseStore.h
//  Common
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 一条常用语，字段与引擎 PhraseEntry 对应
@interface YYIPhrase : NSObject
@property (nonatomic, copy) NSString *content;
@property (nonatomic, copy) NSArray<NSString *> *codes;
@property (nonatomic, assign) BOOL keep;
/// 引擎存的是毫秒时间戳，排序按它倒序
@property (nonatomic, assign) long long updatedAt;
@end

/// 常用语门面：对外只经由本类增删查清，真正落盘在引擎的 yuyan_phrases.txt。
/// 引擎只在键盘扩展里跑，这里读 YYIRime 的引擎接口并解码成 UI 用的模型
@interface YYIPhraseStore : NSObject

#pragma mark - 存储

/// 列出全部常用语：解码引擎 TSV，并按 keep/更新时间倒序
+ (NSArray<YYIPhrase *> *)allPhrases;

/// 新增或覆盖一条常用语：codes 用逗号分隔多套编码，content 为空则忽略
+ (BOOL)addContent:(NSString *)content codes:(NSString *)codes;

/// 保存前预览：按内容前四个汉字派生默认快捷码，无汉字返回空串（不落盘）
+ (NSString *)defaultCodeForContent:(NSString *)content;

+ (BOOL)removeContent:(NSString *)content;

/// 清空常用语
+ (BOOL)clearAll;

#pragma mark - 小工具

/// 引擎会把拼音编码补出九键与小狼毫的键位写法，展示与回填只取拼音那一条
+ (NSString *)displayCodeForCodes:(NSArray<NSString *> *)codes;

@end

NS_ASSUME_NONNULL_END
