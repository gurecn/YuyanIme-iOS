//
//  YYILocalStorageManager.m
//  YYIKeyboard
//
//

#import "YYILocalStorageManager.h"
#import "NSObject+YYIJsonToModel.h"
#import "YYICommonHeader.h"
#import "YYIGroupFileManager.h"
#import "YYIPasteboardStorageModel+WCTTableCoding.h"
#import "YYIDataBase.h"

NSInteger const kYYIMaxHistoryCount = 150;

static NSString *kHasAgreeAgreementVersions = @"kHasAgreeAgreementVersions";

static NSString *kInputSettingKey = @"YYIInputSetting";
static NSString *kEntryCount = @"kEntryCount";
static NSString *kKeyVolume = @"kKeyVolume";
static NSString *kIsKeyVolumeOn = @"kIsKeyVolumeOn";
static NSString *kCandidateFontSize = @"kCandidateFontSize";

/// 本地数据表名称
static NSString *kPasteboardTableName = @"pasteboard";

@interface YYIGroupUserDefaults : NSUserDefaults
@end

@interface YYILocalStorageManager () {
    YYIGroupUserDefaults *_groupUserDefaults;
    YYIDataBase *_database;
}

+ (BOOL)isAppExtension;

@end

@implementation YYIGroupUserDefaults
- (void)setObject:(id)value forKey:(NSString *)defaultName {
    if (![YYILocalStorageManager share].hasFullAccess) {
        return;
    }
    [super setObject:value forKey:defaultName];
}
@end

@implementation YYILocalStorageManager

+ (instancetype)share {
    static YYILocalStorageManager *manager;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[YYILocalStorageManager alloc] init];
    });
    return manager;
}

- (instancetype)init {
    self = [super init];
    if (self) {
#ifdef DEBUG
        [WCTStatistics SetGlobalSQLTrace:^(NSString *sql) {
            NSLog(@"SQL: %@", sql);
        }];
#endif
        _groupUserDefaults = [[YYIGroupUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];

        NSString *filePath = [YYIGroupFileManager commonDBURL].path;

        if (![YYILocalStorageManager isAppExtension]) {
            BOOL hasLaunch = [[NSUserDefaults standardUserDefaults] boolForKey:@"hasLaunch"];
            if (!hasLaunch) {
                [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"hasLaunch"];
                [[NSUserDefaults standardUserDefaults] synchronize];
            }
            if (!hasLaunch && [[NSFileManager defaultManager] fileExistsAtPath:filePath]) {
                [[NSFileManager defaultManager] removeItemAtURL:[YYIGroupFileManager rootDirURL] error:nil];
                [_groupUserDefaults removePersistentDomainForName:YYI_GROUP_IDENTIFER];
            }
        }

        [self initForAPP];
    }
    return self;
}

- (void)reloadUserDefaults {
    _groupUserDefaults = [[YYIGroupUserDefaults alloc] initWithSuiteName:YYI_GROUP_IDENTIFER];
    [self initForAPP];
}

- (void)initForAPP {
    NSArray *version = [_groupUserDefaults arrayForKey:kHasAgreeAgreementVersions];
    NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
    NSString *appVersion = [infoDictionary objectForKey:@"CFBundleShortVersionString"];

    // 是否同意当前版本的协议
    _shouldShowAgreement = ![version containsObject:appVersion];

    // 词条数
    _entryCount = [_groupUserDefaults integerForKey:kEntryCount];

    _keyVolume = [_groupUserDefaults floatForKey:kKeyVolume];
    _isKeyVolumeOn = [_groupUserDefaults boolForKey:kIsKeyVolumeOn];
    float fontSize = [_groupUserDefaults floatForKey:kCandidateFontSize];
    if (fontSize == 0) {
        fontSize = 19;
    }
    _candidateFontSize = fontSize;
}

- (void)createDB {
    NSString *commonDBFilePath = [YYIGroupFileManager commonDBURL].path;

    _database = [[YYIDataBase alloc] initWithPath:commonDBFilePath];

    // 剪贴板
    [_database createTableAndIndexesOfName:kPasteboardTableName withClass:YYIPasteboardStorageModel.class];
}

- (void)agreeToTheAgreement {
    _shouldShowAgreement = NO;
    NSArray *versions = [_groupUserDefaults arrayForKey:kHasAgreeAgreementVersions];
    NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
    NSString *appVersion = [infoDictionary objectForKey:@"CFBundleShortVersionString"];
    if (appVersion && ![versions containsObject:appVersion]) {
        [_groupUserDefaults setObject:[@[appVersion] arrayByAddingObjectsFromArray:versions] forKey:kHasAgreeAgreementVersions];
    }
}

+ (BOOL)isAppExtension {
    static BOOL isAppExtension = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = NSClassFromString(@"UIApplication");
        if (!cls || ![cls respondsToSelector:NSSelectorFromString(@"sharedApplication")]) isAppExtension = YES;
        if ([[[NSBundle mainBundle] bundlePath] hasSuffix:@".appex"]) isAppExtension = YES;
    });
    return isAppExtension;
}

#pragma mark - 剪贴板

- (void)savePasteboardContent:(NSString *)content {
    if (content.length == 0) {
        return;
    }
    YYIPasteboardStorageModel <WCTTableCoding> *model = [YYIPasteboardStorageModel new];
    model.content = content;
    model.createTime = [NSDate date];
    model.modifiedTime = [NSDate date];

    [_database insertOrReplaceObject:model into:kPasteboardTableName];
}

- (NSArray *)queryPasteboardHistory {
    return [_database getObjectsOfClass:YYIPasteboardStorageModel.class
                              fromTable:kPasteboardTableName
                                orderBy:YYIPasteboardStorageModel.modifiedTime.order(WCTOrderedDescending)
                                  limit:kYYIMaxHistoryCount];
}

- (BOOL)deletePasteboardHistory:(NSArray *)contents {
    return [_database deleteObjectsFromTable:kPasteboardTableName where:YYIPasteboardStorageModel.content.in(contents)];
}

- (BOOL)clearPasteboardHistory {
    return [_database deleteAllObjectsFromTable:kPasteboardTableName];
}

#pragma mark - 设置

- (YYIKBSettingModel *)inputSetting {
    NSDictionary *dict = [_groupUserDefaults objectForKey:kInputSettingKey];
    YYIKBSettingModel *settingModel;
    if ([dict isKindOfClass:[NSDictionary class]]) {
        settingModel = [YYIKBSettingModel yyi_objectWithKeyValues:dict];
    }

    if (settingModel == nil) {
        settingModel = [YYIKBSettingModel new];
        settingModel.chineseThink = YES;
        settingModel.showEmoji = YES;
        settingModel.cnEnInput = YES;
        settingModel.datePredict = YES;
    }

    return settingModel;
}

- (void)saveInputSetting:(YYIKBSettingModel *)setting {
    [_groupUserDefaults setObject:[setting yyi_keyValues] forKey:kInputSettingKey];
}

- (void)setKeyVolume:(float)keyVolume {
    _keyVolume = keyVolume;
    [_groupUserDefaults setFloat:_keyVolume forKey:kKeyVolume];
}

- (void)setIsKeyVolumeOn:(float)isKeyVolumeOn {
    _isKeyVolumeOn = isKeyVolumeOn;
    [_groupUserDefaults setBool:_isKeyVolumeOn forKey:kIsKeyVolumeOn];
}

- (void)setCandidateFontSize:(float)candidateFontSize {
    _candidateFontSize = candidateFontSize;
    [_groupUserDefaults setFloat:_candidateFontSize forKey:kCandidateFontSize];
}

- (BOOL)hasFullAccess {
    return ![YYILocalStorageManager isAppExtension] || _hasFullAccess;
}

@end
