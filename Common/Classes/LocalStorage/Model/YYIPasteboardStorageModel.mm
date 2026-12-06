//
//  YYIPasteboardStorageModel.m
//  Common
//
//

#import "YYIPasteboardStorageModel.h"
#import <WCDB/WCDB.h>



@implementation YYIPasteboardStorageModel

WCDB_IMPLEMENTATION(YYIPasteboardStorageModel)

WCDB_SYNTHESIZE(YYIPasteboardStorageModel, content)

WCDB_SYNTHESIZE(YYIPasteboardStorageModel, createTime)
WCDB_SYNTHESIZE(YYIPasteboardStorageModel, modifiedTime)

WCDB_PRIMARY(YYIPasteboardStorageModel, content)
WCDB_INDEX(YYIPasteboardStorageModel, "_index", createTime)

@end
