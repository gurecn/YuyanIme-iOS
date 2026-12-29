//
//  YYIChineseT9Engine.h
//  librime
//
//

#import <Foundation/Foundation.h>
#import "YYIRime.h"
@class YYIRimeContext;
@protocol YYIChineseT9EngineDelegate <NSObject>

/// 引擎回调的结果
/// @param rimeContext 引擎环境
/// @param candidateWords 候选词/联想词
/// @param pinyinWords 候选拼音
/// @param confirmingText 引擎已确认的拼音
/// @param onScreenText 选择完成后最后的结果
- (void)didFetchResult:(YYIRimeContext *)rimeContext
        candidateWords:(NSArray <NSString *> *)candidateWords
           pinyinWords:(NSArray *)pinyinWords
        underLineRange:(NSRange)underLineRange
        confirmingText:(NSString *)confirmingText
          onScreenText:(NSString *)onScreenText;

@end

@interface YYIChineseT9Engine : NSObject
@property (nonatomic, weak) id<YYIChineseT9EngineDelegate> delegate;
@property (nonatomic, assign) BOOL showAssociateWords;
@property (nonatomic, assign) BOOL showEmoji;
@property (nonatomic, assign) BOOL traditionalInput;
@property (nonatomic, assign) BOOL extendedCharset;
@property (nonatomic, assign) BOOL cnEnInput;
@property (nonatomic, assign) BOOL datePredict;

/// 默认九键（t9_pinyin）
- (instancetype)init;
/// 指定 schema；rawPreedit 为 YES 时预编辑直接使用引擎输入串（笔画/乱序17）
- (instancetype)initWithSchema:(YYIRimeSchema)schema rawPreedit:(BOOL)rawPreedit;

- (void)inputKeyWithKeyString:(NSString *)keyString;

/// 选择候选拼音，索引与引擎返回的候选拼音列表一致
- (void)selectPinyinAtIndex:(NSInteger)index;

///分词
- (BOOL)separateWord;

/// 选择候选词
/// @param index 候选词索引
- (BOOL)selectCandidateAtIndex:(size_t)index;

/// 判断候选词是否来自用户词典（仅这类词允许删除）
- (BOOL)isUserDictCandidateAtIndex:(size_t)index;

/// 删除用户词典中的候选词，成功后自动刷新候选
- (BOOL)deleteUserDictCandidateAtIndex:(size_t)index;

- (NSArray *)candidateListFromIndex:(NSInteger)index;

/// 刷新联想词
/// @param word 关键词
/// @param index 开始位置
- (NSArray *)associateListForWord:(NSString *)word fromIndex:(int)index;

/// 删除/退格
- (BOOL)backspace;

/// 重置
- (void)reset;
@end


