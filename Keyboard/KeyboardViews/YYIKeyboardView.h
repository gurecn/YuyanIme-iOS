//
//  YYIKeyboardView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>
#import "YYIKeyActionEnum.h"
#import "YYIKeyboardType.h"
@class YYIKeyboardView;
@class YYIKeyButton;
@class YYIBubbleView;

@protocol YYIKeyboardViewDelegate <NSObject>

/// 上屏内容
/// @param keyboardView 键盘
/// @param text 上屏内容
- (void)keyboardView:(YYIKeyboardView *)keyboardView confirmText:(NSString *)text;


/// 上屏英文单词
/// @param keyboardView 键盘
/// @param word 英文单词
- (void)keyboardView:(YYIKeyboardView *)keyboardView confirmEnglishWord:(NSString *)word;

/// 操作按钮
- (void)keyboardView:(YYIKeyboardView *)keyboardView shouldDoAction:(YYIKeyAction)action;

/// 移动光标
- (void)keyboardView:(YYIKeyboardView *)keyboardView moveCursorBy:(NSInteger)offset;

/// 引擎处理过的数据
/// @param keyboardView 输入法键盘
/// @param candidateWords 候选词列表
/// @param aPinyinWords 九键状态下，存在多种拼音组合
/// @param aConfirmingPinyin 确定的拼音组合
- (void)keyboardView:(YYIKeyboardView *)keyboardView
      candidateWords:(NSArray<NSString *> *)candidateWords
              pinyin:(NSArray<NSString *> *)aPinyinWords
    confirmingPinyin:(NSString *)aConfirmingPinyin
      underLineRange:(NSRange)underLineRange;
@end

@interface YYIKeyboardView : UIView


+ (__kindof YYIKeyboardView *)keyboardView:(YYIKeyboardType)type needsInputModeSwitchKey:(BOOL)needsInputModeSwitchKey;

@property (nonatomic, weak) UIView *hostView;

@property (nonatomic, weak) UIInputViewController *inputVC;

@property (nonatomic, weak) YYIBubbleView *bubbleView;

@property (nonatomic, assign) UIReturnKeyType returnKeyType;
@property (nonatomic, assign) BOOL needsInputModeSwitchKey;

/// 空格选择联想词
@property (nonatomic, assign) BOOL spaceSelectedCandidateWords;

/// 是否显示联想词
@property (nonatomic, assign) BOOL showAssociateWords;

/// 是否显示表情
@property (nonatomic, assign) BOOL showEmoji;

/// 繁体输入
@property (nonatomic, assign) BOOL traditionalInput;
@property (nonatomic, assign) BOOL extendedCharset;

/// 中英混输
@property (nonatomic, assign) BOOL cnEnInput;

/// 中文联想显示时间
@property (nonatomic, assign) BOOL datePredict;

/// 英文拼写模式（关闭时为直输模式，按键直接上屏）
@property (nonatomic, assign) BOOL searchEnglishCell;

/// 英文单词自动追加空格
@property (nonatomic, assign) BOOL spaceAuto;

/// 滑动空格键移动光标
@property (nonatomic, assign) BOOL spaceSwipeMoveCursor;

/// 触发移动光标所需距离（pt）
@property (nonatomic, assign) CGFloat spaceSwipeCursorSpeed;

/// 按键气泡
@property (nonatomic, assign) BOOL keyboardBalloonShow;

/// 按键长按灵敏度（毫秒，100–700，默认 400）
@property (nonatomic, assign) NSInteger longPressTimeout;

/// 乱序17键盘显示左侧拼音选择
@property (nonatomic, assign) BOOL lx17WithLeftPrefix;

/// 候选展开面板是否显示左侧拼音列
@property (nonatomic, assign, readonly) BOOL showsCandidatePinyin;


@property (nonatomic, weak) id<YYIKeyboardViewDelegate>delegate;


/// 键盘切换按钮
@property (nonatomic, strong) UIButton *nextButton;

/// 选择候选词
/// @param index 候选词位置索引
- (void)selectCandidateAt:(NSInteger)index;
- (NSArray *)loadMoreCandidateWordsFromIndex:(NSInteger)index;

/// 判断候选词是否来自用户词典（仅这类词允许删除）
- (BOOL)isUserDictCandidateAtIndex:(NSInteger)index;

/// 删除用户词典中的候选词，成功后由引擎回调刷新候选
- (BOOL)deleteUserDictCandidateAtIndex:(NSInteger)index;
/// 重置引擎
- (void)reset;


// 删除一个输入
- (void)backDelete;

// 选择拼音候选，索引与引擎返回的候选拼音列表一致
- (void)selectedPinyinAtIndex:(NSInteger)index;

/// 更新联想词
/// @param keyword 关键词
- (void)inputTextDidChange:(NSString *)keyword;
@end


