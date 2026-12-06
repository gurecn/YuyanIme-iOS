//
//  YYIPasteboardStorageModel+WCTTableCoding.h
//  Common
//
//

#import "YYIPasteboardStorageModel.h"
#import <WCDB/WCDB.h>


@interface YYIPasteboardStorageModel (WCTTableCoding)<WCTTableCoding>
WCDB_PROPERTY(content)
WCDB_PROPERTY(createTime)
WCDB_PROPERTY(modifiedTime)
@end


