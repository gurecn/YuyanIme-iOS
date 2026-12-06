//
//  YYILocalStorageManager.h
//  YYIKeyboard
//
//

#import <Foundation/Foundation.h>
#import "YYIKBSettingModel.h"

extern NSInteger const kYYIMaxHistoryCount;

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

@property (nonatomic, assign) float keyVolume;
@property (nonatomic, assign) float isKeyVolumeOn;
@property (nonatomic, assign) float candidateFontSize;

@property (nonatomic, assign) BOOL hasFullAccess;

#pragma mark - 仅 App

@property (nonatomic, assign) BOOL shouldShowAgreement;
- (void)agreeToTheAgreement;

@end
