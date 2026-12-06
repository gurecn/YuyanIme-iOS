//
//  YYISlider.h
//  KeyboardLayout
//
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface YYISlider : UIView
@property (nonatomic, copy) void(^valueDidChanged)(NSInteger value);

@property (nonatomic, assign) NSInteger value;
@property (nonatomic, assign) NSInteger count;
@property (nonatomic, strong) UIColor *minimumTrackTintColor;
@property (nonatomic, strong) UIColor *maximumTrackTintColor;
@property (nonatomic, strong) UIColor *spaceLineColor;
@end

NS_ASSUME_NONNULL_END
