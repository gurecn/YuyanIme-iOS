//
//  YYIEmptyView.h
//  Common
//
//

#import "YYIXibView.h"



@interface YYIEmptyView : YYIXibView
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, assign) CGFloat  topOffset ;
+ (YYIEmptyView *)emptyViewWithImage:(UIImage *)image message:(NSString *)message;
@end


