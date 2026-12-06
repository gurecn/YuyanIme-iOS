//
//  YYIKeyboardSettingModel.m
//  Keyboard
//
//

#import "YYIKeyboardSettingModel.h"

@implementation YYIKeyboardSettingModel
+ (instancetype)modelWithImageName:(NSString *)imageName title:(NSString *)title operation:(YYIKeyboardOperation)operation {
    YYIKeyboardSettingModel *model = [YYIKeyboardSettingModel new];
    model.imageName = imageName;
    model.title = title;
    model.operation = operation;
    
    return model;
}
@end
