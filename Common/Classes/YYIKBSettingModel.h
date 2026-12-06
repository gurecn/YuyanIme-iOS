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

/// 中英混输
@property (nonatomic, assign) BOOL cnEnInput;

/// 中文联想显示时间
@property (nonatomic, assign) BOOL datePredict;

/// 首字母大写
@property (nonatomic, assign) BOOL autoShift;
@end

NS_ASSUME_NONNULL_END

