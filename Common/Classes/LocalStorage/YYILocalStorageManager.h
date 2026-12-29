//
//  YYILocalStorageManager.h
//  YYIKeyboard
//
//

#import <Foundation/Foundation.h>
#import "YYIKBSettingModel.h"

extern NSInteger const kYYIMaxHistoryCount;

#pragma mark - 设置键（与 Android 统一）

extern NSString * const YYISettingKeyChineseJianFanEnable;
extern NSString * const YYISettingKeyChineseExtendedCharsetEnable;
extern NSString * const YYISettingKeyChineseAssociationEnable;
extern NSString * const YYISettingKeyChineseAssociationDateEnable;
extern NSString * const YYISettingKeySpaceThinkEnable;
extern NSString * const YYISettingKeyCnEnInputEnable;
extern NSString * const YYISettingKeySearchEnglishCellEnable;
extern NSString * const YYISettingKeyAbcSpaceAutoEnable;
extern NSString * const YYISettingKeyEmojiInputEnable;
extern NSString * const YYISettingKeyDoublePinyinSchemaMode;
extern NSString * const YYISettingKeyKeyboardMnemonicShowEnable;
extern NSString * const YYISettingKeySpaceSwipeMoveCursor;
extern NSString * const YYISettingKeySwipeMoveCursorSpeed;
extern NSString * const YYISettingKeyKeyboardBalloonShowEnable;
extern NSString * const YYISettingKeyLongPressTimeout;
extern NSString * const YYISettingKeyLx17WithLeftPrefixEnable;
extern NSString * const YYISettingKeyCandidateSize;
extern NSString * const YYISettingKeyKeyPressSoundEnable;
extern NSString * const YYISettingKeyKeyPressSoundLevel;
extern NSString * const YYISettingKeyKeyPressVibrationEnable;
extern NSString * const YYISettingKeyKeyPressVibrationLevel;

@interface YYILocalStorageManager : NSObject

+ (instancetype)share;

/// 当前进程是否为键盘扩展
+ (BOOL)isAppExtension;

- (void)reloadUserDefaults;
- (void)createDB;

/// 词条数
@property (nonatomic, assign) long long entryCount;

#pragma mark - 剪贴板

- (void)savePasteboardContent:(NSString *)content;
- (NSArray *)queryPasteboardHistory;
- (BOOL)deletePasteboardHistory:(NSArray *)contents;
- (BOOL)clearPasteboardHistory;

#pragma mark - 设置

- (YYIKBSettingModel *)inputSetting;
- (void)saveInputSetting:(YYIKBSettingModel *)setting;

/// 英文拼写模式开关（默认 YES；NO 为直输模式）。轻量读写，供键盘按键时实时同步
- (BOOL)searchEnglishCellEnabled;
- (void)setSearchEnglishCellEnabled:(BOOL)enabled;

/// 候选词字号（18/21/24/30/40，默认 24，持久化键 candidate_size）
@property (nonatomic, assign) float candidateFontSize;

/// 按键音效开关（默认 YES）
@property (nonatomic, assign) BOOL keyPressSoundEnable;
/// 按键音量 0–100（默认 50）
@property (nonatomic, assign) NSInteger keyPressSoundLevel;
/// 按键振动开关（默认 YES）
@property (nonatomic, assign) BOOL keyPressVibrationEnable;
/// 按键振动 1 跟随系统 / 2 弱 / 3 较弱 / 4 适中 / 5 较强 / 6 强（默认 1）
@property (nonatomic, assign) NSInteger keyPressVibrationLevel;

@property (nonatomic, assign) BOOL hasFullAccess;

#pragma mark - 仅 App

@property (nonatomic, assign) BOOL shouldShowAgreement;
- (void)agreeToTheAgreement;

@end
