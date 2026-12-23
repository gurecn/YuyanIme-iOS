//
//  YYIKeyboardSettingModel.m
//  Keyboard
//
//

#import "YYIKeyboardSettingModel.h"
#import "YYIKeyboardLocalStorage.h"

@implementation YYIKeyboardSettingModel
+ (instancetype)modelWithImageName:(NSString *)imageName title:(NSString *)title operation:(YYIKeyboardOperation)operation {
    YYIKeyboardSettingModel *model = [YYIKeyboardSettingModel new];
    model.imageName = imageName;
    model.title = title;
    model.operation = operation;
    
    return model;
}

+ (instancetype)modelWithMenuID:(NSString *)menuID {
    YYIKeyboardSettingModel *model = [YYIKeyboardSettingModel new];
    model.menuID = menuID;
    if ([menuID isEqualToString:YYIMenuItemEmojicon]) {
        model.imageName = @"ic_menu_emoji";
        model.title = @"表情";
        model.operation = YYIKeyboardOperationEmoji;
    } else if ([menuID isEqualToString:YYIMenuItemSwitchKeyboard]) {
        model.imageName = @"ic_menu_keyboard";
        model.title = @"键盘选择";
        model.operation = YYIKeyboardOperationSelectKeyboardLayout;
    } else if ([menuID isEqualToString:YYIMenuItemClipBoard]) {
        model.imageName = @"ic_menu_clipboard";
        model.title = @"剪贴板";
        model.operation = YYIKeyboardOperationClipboard;
    } else if ([menuID isEqualToString:YYIMenuItemPhrases]) {
        model.imageName = @"ic_menu_phrases";
        model.title = @"常用语";
        model.operation = YYIKeyboardOperationShortcutPhrase;
    } else if ([menuID isEqualToString:YYIMenuItemKeyboardHeight]) {
        model.imageName = @"ic_menu_height";
        model.title = @"键盘调节";
        model.operation = YYIKeyboardOperationAdjustKeyboard;
    } else if ([menuID isEqualToString:YYIMenuItemOneHanded]) {
        model.imageName = @"ic_menu_one_hand";
        model.title = @"单手模式";
        model.operation = YYIKeyboardOperationOneHanded;
    } else if ([menuID isEqualToString:YYIMenuItemCustom]) {
        model.imageName = @"ic_menu_custom";
        model.title = @"定制工具栏";
        model.operation = YYIKeyboardOperationCustom;
    } else if ([menuID isEqualToString:YYIMenuItemSettings]) {
        model.imageName = @"ic_menu_setting";
        model.title = @"更多设置";
        model.operation = YYIKeyboardOperationShowMoreSetting;
    }
    return model;
}
@end
