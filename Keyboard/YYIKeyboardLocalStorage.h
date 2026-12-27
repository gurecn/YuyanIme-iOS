//
//  YYIKeyboardLocalStorage.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>

typedef NS_ENUM (NSInteger, YYIDefaultKeyboardType) {
    YYIDefaultKeyboardTypeNineZh = 0,
    YYIDefaultKeyboardTypeFullZh,
    YYIDefaultKeyboardTypeFullEn,
    YYIDefaultKeyboardTypeDoublePinyin,
    YYIDefaultKeyboardTypeLx17,
    YYIDefaultKeyboardTypeStroke
};

@interface YYIKeyboardLocalStorage : NSObject

/// 菜单项 ID，取值与 Android SkbMenuMode 名称保持一致
extern NSString *const YYIMenuItemEmojicon;
extern NSString *const YYIMenuItemSwitchKeyboard;
extern NSString *const YYIMenuItemClipBoard;
extern NSString *const YYIMenuItemPhrases;
extern NSString *const YYIMenuItemKeyboardHeight;
extern NSString *const YYIMenuItemOneHanded;
extern NSString *const YYIMenuItemSettings;
extern NSString *const YYIMenuItemCustom;

+ (instancetype)share;
/// 键盘类型
@property (nonatomic, assign) NSInteger keyboardType;
@property (nonatomic, assign) NSInteger chineseKeyboardType;

/// 菜单定制：设置面板顺序（全部菜单项）与工具栏项目（可为空），存 App Group 共享 defaults，不进备份
@property (nonatomic, copy, readonly) NSArray<NSString *> *menuOrderItems;
@property (nonatomic, copy, readonly) NSArray<NSString *> *menuBarItems;
+ (NSArray<NSString *> *)allMenuItemIDs;
+ (NSArray<NSString *> *)defaultMenuOrder;
+ (NSArray<NSString *> *)defaultMenuBar;
- (void)saveMenuOrder:(NSArray<NSString *> *)items;
- (void)saveMenuBar:(NSArray<NSString *> *)items;

/// 键盘几何：按键区高度（默认 215）、宽度比例（默认 1）、水平偏移比例（-1~1，默认 0）
@property (nonatomic, assign) CGFloat keyboardHeight;
@property (nonatomic, assign) CGFloat keyboardWidthRatio;
@property (nonatomic, assign) CGFloat keyboardOffsetXRatio;

/// 单手模式开关与独立固定态几何：默认右手（偏移 1）、宽度 0.8、高度沿用主键盘默认
@property (nonatomic, assign, getter=isOneHandedEnabled) BOOL oneHandedEnabled;
@property (nonatomic, assign) CGFloat oneHandedKeyboardHeight;
@property (nonatomic, assign) CGFloat oneHandedWidthRatio;
@property (nonatomic, assign) CGFloat oneHandedOffsetXRatio;
/// 把当前几何写入本地存储
- (void)saveGeometry;
/// 重新选择存储并读回最新值（键盘扩展每次出现时调用，用于感知完全访问切换与宿主写入）
- (void)reloadFromDefaults;

/// 粘贴板内容
@property (nonatomic, copy) NSString *lastPasteboardContent;

@end

