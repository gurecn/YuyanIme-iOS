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
extern NSString * const YYISettingKeyChineseAssociationEnable;
extern NSString * const YYISettingKeyChineseAssociationDateEnable;
extern NSString * const YYISettingKeySpaceThinkEnable;
extern NSString * const YYISettingKeyCnEnInputEnable;
extern NSString * const YYISettingKeyAutoShiftEnable;
extern NSString * const YYISettingKeyEmojiInputEnable;
extern NSString * const YYISettingKeyDoublePinyinSchemaMode;
extern NSString * const YYISettingKeyKeyboardMnemonicShowEnable;
extern NSString * const YYISettingKeySpaceSwipeMoveCursor;
extern NSString * const YYISettingKeySwipeMoveCursorSpeed;
extern NSString * const YYISettingKeyCandidateSize;
extern NSString * const YYISettingKeyKeyPressSoundVolume;

@interface YYILocalStorageManager : NSObject

+ (instancetype)share;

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

/// 候选词字号（18/21/24/30/40，默认 24，持久化键 candidate_size）
@property (nonatomic, assign) float candidateFontSize;

/// 按键音量（0–40，默认 0：0–4 系统默认音效，5–10 静音，11–40 音量 (value-10)/30）
@property (nonatomic, assign) NSInteger keyPressSoundVolume;
/// 按键音量开关状态（5–10 视为关闭，其余视为开启）
@property (nonatomic, readonly) BOOL isKeySoundOn;
/// 按键音效播放音量 0–1
@property (nonatomic, readonly) float keyPressSoundVolumeLevel;

@property (nonatomic, assign) BOOL hasFullAccess;

#pragma mark - 仅 App

@property (nonatomic, assign) BOOL shouldShowAgreement;
- (void)agreeToTheAgreement;

@end
