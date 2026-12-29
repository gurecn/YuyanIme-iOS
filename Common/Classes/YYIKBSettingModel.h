//
//  YYIKBSettingModel.h
//  YYIKeyboard
//
//

#import <Foundation/Foundation.h>


NS_ASSUME_NONNULL_BEGIN


@interface YYIKBSettingModel : NSObject

/// 中文联想
@property (nonatomic, assign) BOOL chineseThink;

/// 空格联想
@property (nonatomic, assign) BOOL spaceThink;

/// 显示表情
@property (nonatomic, assign) BOOL showEmoji;


/// 繁体
@property (nonatomic, assign) BOOL jianFanChange;

/// 生僻字（扩展区汉字，默认关闭）
@property (nonatomic, assign) BOOL extendedCharset;

/// 中英混输
@property (nonatomic, assign) BOOL cnEnInput;

/// 中文联想显示时间
@property (nonatomic, assign) BOOL datePredict;

/// 英文拼写模式（单词自动补全，对应 long_press Shift 菜单的拼写/直输模式）
@property (nonatomic, assign) BOOL searchEnglishCell;

/// 英文单词自动追加空格（依赖拼写模式）
@property (nonatomic, assign) BOOL abcSpaceAuto;

/// 双拼方案（flypy/natural/abc/mspy/sogou/ziguang）
@property (nonatomic, copy) NSString *doublePinyinSchema;

/// 双拼按键提示
@property (nonatomic, assign) BOOL doublePinyinMnemonic;

/// 滑动空格键移动光标
@property (nonatomic, assign) BOOL spaceSwipeMoveCursor;

/// 触发移动光标所需距离（pt）
@property (nonatomic, assign) NSInteger spaceSwipeMoveCursorSpeed;

/// 按键气泡
@property (nonatomic, assign) BOOL keyboardBalloonShow;

/// 按键长按灵敏度（毫秒，100–700，默认 400）
@property (nonatomic, assign) NSInteger longPressTimeout;

/// 乱序17键盘显示左侧拼音选择
@property (nonatomic, assign) BOOL lx17WithLeftPrefix;

/// 双拼方案标识（flypy/natural/abc/mspy/sogou/ziguang）
+ (NSArray<NSString *> *)doublePinyinSchemaIdentifiers;
/// 双拼方案显示名
+ (NSString *)doublePinyinDisplayNameForSchema:(NSString *)schema;
@end

NS_ASSUME_NONNULL_END

