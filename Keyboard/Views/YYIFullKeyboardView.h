//
//  YYIFullKeyboardView.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>
@class YYIFullKeyboardView;
@protocol YYIFullKeyboardViewDelegate <NSObject>

- (void)fullKeyboardView:(YYIFullKeyboardView *)fullKeyboardView updateView:(__kindof UIView *)view atIndexPath:(NSIndexPath *)indexPath;

@end

@interface YYIFullKeyboardView : UIView
@property (nonatomic, weak) id<YYIFullKeyboardViewDelegate>delegate;
- (void)registerButton:(Class)buttonClass;

- (void)reloadData;
@end

