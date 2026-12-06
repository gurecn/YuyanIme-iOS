//
//  YYIRimeComposition.h
//  Pods
//
//

#import <Foundation/Foundation.h>

@interface YYIRimeComposition : NSObject
@property (nonatomic, assign) NSInteger selectionStart;
@property (nonatomic, strong) NSString *preeditedText;

/// 九键下，格式化后的内容（数字转拼音），开启智能纠错、模糊音后，长度可能会小于inputText
@property (nonatomic, strong) NSString *formatPreeditedText;
@end


