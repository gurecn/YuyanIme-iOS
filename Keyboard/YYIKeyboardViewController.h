//
//  KeyboardViewController.h
//  Keyboard
//
//

#import <UIKit/UIKit.h>

#ifdef DEBUG
# define YYILOG(format,...) NSLog(format,##__VA_ARGS__);
#else
# define YYILOG(format,...)
#endif

@interface YYIKeyboardViewController : UIInputViewController

-(void)freeSubviews;

@end
