//
//  YYIPasteboardStorageModel.h
//  Common
//
//

#import <Foundation/Foundation.h>

@interface YYIPasteboardStorageModel : NSObject

@property (nonatomic, copy) NSString *content;
@property (nonatomic, strong) NSDate *createTime;
@property (nonatomic, strong) NSDate *modifiedTime;

@end
