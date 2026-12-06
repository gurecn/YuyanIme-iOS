//
//  YYIRimeContext.h
//  Pods
//
//

#import <Foundation/Foundation.h>
#import "YYIRimeComposition.h"


@interface YYIRimeContext : NSObject
@property (nonatomic, strong) YYIRimeComposition *composition;

@property (nonatomic, copy) NSString *input;
@end


