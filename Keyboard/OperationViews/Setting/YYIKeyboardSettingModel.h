//
//  YYIKeyboardSettingModel.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>
#import "YYIKeyboardOperationEnum.h"


@interface YYIKeyboardSettingModel : NSObject
@property (nonatomic, copy) NSString *imageName;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) YYIKeyboardOperation operation;
/// 菜单项 ID（见 YYIKeyboardLocalStorage）
@property (nonatomic, copy) NSString *menuID;
+ (instancetype)modelWithImageName:(NSString *)imageName title:(NSString *)title operation:(YYIKeyboardOperation)operation;
+ (instancetype)modelWithMenuID:(NSString *)menuID;
@end
