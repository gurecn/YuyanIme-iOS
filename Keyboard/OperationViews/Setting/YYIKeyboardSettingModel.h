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
+ (instancetype)modelWithImageName:(NSString *)imageName title:(NSString *)title operation:(YYIKeyboardOperation)operation;
@end

