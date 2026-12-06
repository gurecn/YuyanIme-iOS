//
//  YYIPasteboardMonitor.h
//  Keyboard
//
//

#import <Foundation/Foundation.h>


@protocol YYIPasteboardMonitorDelegate <NSObject>

- (void)pasteboardDidChanged:(NSString *)string;

@end

@interface YYIPasteboardMonitor : NSObject

-(void)addDelegate:(id<YYIPasteboardMonitorDelegate>)delegate;

+ (instancetype)share;
- (void)start;
- (void)stop;
- (void)reset;
@end

