//
//  YYIBubbleView.h
//  Keyboard
//
//

#import "YYIXibView.h"

#import "YYIBubbleActionDelegate.h"

@interface YYIBubbleView : YYIXibView <YYIBubbleActionDelegate>

@property (nonatomic, assign, readonly) NSInteger selectedIndex;
@end

