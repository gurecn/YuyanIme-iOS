//
//  YYIButtonContainerView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>
@class YYISymbolsModel;
#import "YYIKeyActionEnum.h"

#import "YYIBubbleActionDelegate.h"

typedef NS_ENUM (NSUInteger, YYIKeyButtonDisplayType) {

    YYIKeyButtonTypeCharacter = 0,
    YYIKeyButtonTypeAction = 1,
    YYIKeyButtonTypeSend = 2
};


@interface YYIKeyButton : UIButton

/// 按键数据源
@property (nonatomic, strong) YYISymbolsModel *model;
@property (nonatomic, assign) YYIKeyButtonDisplayType displayType;
@property (nonatomic, weak) id<YYIBubbleActionDelegate> delegate;
@property (nonatomic, copy) void(^gestureComplete)(NSString *contet);
@property (nonatomic, assign) BOOL showTapBubble;
/// 按键长按灵敏度（毫秒，100–700，默认 400）
@property (nonatomic, assign) NSInteger longPressTimeout;

/// 滑动空格键移动光标
@property (nonatomic, assign) BOOL spaceSwipeMoveCursor;
/// 触发移动光标所需距离（pt）
@property (nonatomic, assign) CGFloat spaceSwipeCursorSpeed;
/// 移动光标回调：-1 左移，1 右移
@property (nonatomic, copy) void(^spaceCursorMoveHandler)(NSInteger dir);
@end


