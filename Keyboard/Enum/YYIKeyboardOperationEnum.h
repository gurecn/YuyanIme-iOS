//
//  YYIKeyboardActionEnum.h
//  YYIKeyboard
//
//

#ifndef YYIKeyboardActionEnum_h
#define YYIKeyboardActionEnum_h

typedef NS_ENUM (NSUInteger, YYIKeyboardOperation) {
    YYIKeyboardOperationUnknown = 0,
    /// 打开键盘设置
    YYIKeyboardOperationSetting,
    /// 打开键盘布局设置
    YYIKeyboardOperationSelectKeyboardLayout,
    /// 显示粘贴板
    YYIKeyboardOperationClipboard,
    /// 显示常用语
    YYIKeyboardOperationShortcutPhrase,
    /// 显示Emoji
    YYIKeyboardOperationEmoji,
    /// 收起键盘
    YYIKeyboardOperationDismissKeyboard,
    /// 打开APP跳转 更多设置
    YYIKeyboardOperationShowMoreSetting,
    /// 键盘调整（高度/宽度/水平位置）
    YYIKeyboardOperationAdjustKeyboard,
    /// 进入菜单定制（定制工具栏）
    YYIKeyboardOperationCustom,
    /// 退出菜单定制编辑态
    YYIKeyboardOperationMenuEditDone,

    /// 移除操作页面
    YYIKeyboardOperationRemove,
    
    /// 输入框上的删除操作
    YYIKeyboardOperationBackDelete,

    /// 切换键盘布局
    YYIKeyboardOperationToFullZh,
    YYIKeyboardOperationToNineZh,
    YYIKeyboardOperationToFullEn,
    YYIKeyboardOperationToDoublePinyin,
    YYIKeyboardOperationToLx17,
    YYIKeyboardOperationToStroke,
    /// 单手模式开关
    YYIKeyboardOperationOneHanded,
};

#endif /* YYIKeyboardActionEnum_h */

