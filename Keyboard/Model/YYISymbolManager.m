//
//  YYISymbolManager.m
//  YYIKeyboard
//
//

#import "YYISymbolManager.h"

#import "YYISymbolsModel.h"
#import "NSObject+YYIJsonToModel.h"

@implementation YYISymbolManager

static YYISymbolsModel *YYIMakeSymbol(NSString *symbol,
                                      NSString *subSymbol,
                                      NSString *inputKey,
                                      NSString *mnemonic,
                                      YYIKeyAction action,
                                      NSInteger displayType,
                                      NSString *imageName,
                                      NSString *highlightedImageName) {
    YYISymbolsModel *model = [YYISymbolsModel new];
    model.symbol = symbol;
    model.subSymbol = subSymbol;
    model.inputKey = inputKey;
    model.mnemonic = mnemonic;
    model.keyAction = action;
    model.displayType = displayType;
    model.imageName = imageName;
    model.highlightedImageName = highlightedImageName;
    if (action == YYIKeyActionCharacter && inputKey.length > 0) {
        model.code = inputKey;
    }
    return model;
}

/// 复制九键底部按键（含地球键/空格/中英/发送），供笔画与乱序17复用
static NSMutableArray<YYISymbolsModel *> *YYINineBottomKeys(BOOL switchKey) {
    YYINineChineseModel *nine = [YYISymbolManager nineChineseKeyboardSymbolWithSwitchKey:switchKey];
    return [nine.bottomKeys mutableCopy];
}

+ (YYINineChineseModel *)strokeKeyboardSymbolWithSwitchKey:(BOOL)switchKey {
    YYINineChineseModel *model = [YYINineChineseModel new];

    YYINineChineseModel *nine = [YYISymbolManager nineChineseKeyboardSymbolWithSwitchKey:switchKey];
    model.punctuations = nine.punctuations;

    NSArray<NSString *> *symbols = @[@"一", @"丨", @"丿", @"丶", @"⼄", @"通配", @"分词", @"-", @"="];
    // 笔画 prism 由 speller/algebra 的 xform 转成大写编码，送小写查不到音节
    NSArray<NSString *> *inputKeys = @[@"H", @"S", @"P", @"N", @"Z", @"X", @"", @"-", @"="];
    NSMutableArray<YYISymbolsModel *> *inputs = [NSMutableArray array];
    for (NSInteger index = 0; index < symbols.count; index++) {
        BOOL isParticiple = index == 6;
        YYIKeyAction action = isParticiple ? YYIKeyActionParticiple : YYIKeyActionCharacter;
        [inputs addObject:YYIMakeSymbol(symbols[index],
                                        [NSString stringWithFormat:@"%ld", (long)(index + 1)],
                                        inputKeys[index],
                                        nil,
                                        action,
                                        0,
                                        nil,
                                        nil)];
    }
    model.inputs = inputs;

    model.rightKeys = @[
        YYIMakeSymbol(@"删除", nil, nil, nil, YYIKeyActionDelete, 1, @"sdk_skb_key_delete_icon", @"sdk_skb_key_delete_icon"),
        YYIMakeSymbol(@"重输", nil, nil, nil, YYIKeyActionClear, 1, nil, nil),
        YYIMakeSymbol(@"@", nil, nil, nil, YYIKeyActionCharacter, 1, nil, nil),
    ];

    model.bottomKeys = YYINineBottomKeys(switchKey);
    return model;
}

+ (YYINineChineseModel *)lx17KeyboardSymbolWithSwitchKey:(BOOL)switchKey {
    YYINineChineseModel *model = [YYINineChineseModel new];

    YYINineChineseModel *nine = [YYISymbolManager nineChineseKeyboardSymbolWithSwitchKey:switchKey];
    model.punctuations = nine.punctuations;

    NSArray<NSString *> *titles = @[@"HP", @"Sh", @"Zh", @"B", @"oXv", @"MS",
                                    @"L", @"D", @"Y", @"WZ", @"JK", @"NR",
                                    @"Ch", @"Q~", @"G", @"FC", @"T"];
    NSArray<NSString *> *inputKeys = @[@"h", @"s", @"z", @"b", @"x", @"m",
                                       @"l", @"d", @"y", @"w", @"j", @"n",
                                       @"c", @"q", @"g", @"f", @"t"];
    NSArray<NSString *> *mnemonics = @[@"a ia ua", @"en in", @"ang iao", @"ao iong", @"uai uan", @"ie uo",
                                       @"ai ue", @"u", @"eng ing", @"e", @"i", @"an",
                                       @"iang ui", @"ian uang", @"ei un", @"iu ou", @"er ong"];
    // 长按候选，顺序与 titles 对齐，取 Android PopupPreset 对应键的条目；
    // 键面不显示小符号副标（Android 的 labelSmall），所以不带 PopupSmallPreset 的标点
    NSArray<NSString *> *choices = @[@"H,P,A,h,p,a", @"sh,Sh", @"zh,Zh", @"b,B", @"V,X,O,³,v,x,o", @"s,m,S,M",
                                     @"l,L", @"d,D", @"y,Y", @"Z,W,E,⁵,z,w,e", @"I,K,J,⁶,i,k,j", @"r,n,R,N",
                                     @"Ch,ch", @"q,Q", @"g,G", @"f,C,c,F", @"t,T"];
    NSMutableArray<YYISymbolsModel *> *inputs = [NSMutableArray array];
    for (NSInteger index = 0; index < titles.count; index++) {
        YYISymbolsModel *input = YYIMakeSymbol(titles[index], nil, inputKeys[index], mnemonics[index],
                                               YYIKeyActionCharacter, 0, nil, nil);
        input.chars = choices[index];
        // 不滑动松开时默认落在第一项（对应 Android 弹窗初始焦点在 keys[0]）
        input.charsAligment = -1;
        [inputs addObject:input];
    }
    [inputs addObject:YYIMakeSymbol(@"删除", nil, nil, nil, YYIKeyActionDelete, 1, @"sdk_skb_key_delete_icon", @"sdk_skb_key_delete_icon")];
    model.inputs = inputs;

    // 乱序17 没有右侧功能列，数字键并入底部
    NSMutableArray<YYISymbolsModel *> *bottomKeys = YYINineBottomKeys(switchKey);
    __block NSInteger symbolIndex = NSNotFound;
    [bottomKeys enumerateObjectsUsingBlock:^(YYISymbolsModel *obj, NSUInteger idx, BOOL *stop) {
        if (obj.keyAction == YYIKeyActionToSymbol) {
            symbolIndex = idx;
            *stop = YES;
        }
    }];
    YYISymbolsModel *numberKey = YYIMakeSymbol(@"123", nil, nil, nil, YYIKeyActionToNum, 1, nil, nil);
    if (symbolIndex != NSNotFound && symbolIndex + 1 <= (NSInteger)bottomKeys.count) {
        [bottomKeys insertObject:numberKey atIndex:symbolIndex + 1];
    } else {
        [bottomKeys insertObject:numberKey atIndex:0];
    }
    model.bottomKeys = bottomKeys;
    return model;
}

+ (NSArray *)allChineseKeyboardSymbol:(BOOL)switchKey  {
    NSString *fileName = @"FullChinese";
    if (switchKey) {
        fileName = @"FullChineseWithSwitchKey";
    }
    NSArray *dataArray = [NSArray arrayWithContentsOfFile:[[NSBundle mainBundle] pathForResource:fileName ofType:@"plist"]];
    NSMutableArray *allArray = [NSMutableArray array];
    
    for (NSArray *array in dataArray) {
        NSArray *symbols = [YYISymbolsModel yyi_objectArrayWithKeyValuesArray:array];
        if (symbols) {
            [allArray addObject:symbols];
        }
    }
    
    return allArray;
}

+ (NSArray *)getAllEnglishKeyboardSymbol {
    NSArray *dataArray = [NSArray arrayWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"FullEnglish" ofType:@"plist"]];
    NSMutableArray *allArray = [NSMutableArray array];
    
    for (NSArray *array in dataArray) {
        NSArray *symbols = [YYISymbolsModel yyi_objectArrayWithKeyValuesArray:array];
        if (symbols) {
            [allArray addObject:symbols];
        }
    }
    return allArray;
}

+ (YYINineChineseModel *)nineChineseKeyboardSymbolWithSwitchKey:(BOOL)switchKey {
    NSString *fileName = @"NineChinese";
    if (switchKey) {
        fileName = @"NineChineseWithSwitchKey";
    }
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:fileName ofType:@"plist"]];
    YYINineChineseModel *model = [YYINineChineseModel yyi_objectWithKeyValues:dataDict];
    return model;
}

+ (YYINineNumberModel *)getNineNumberKeyboardSymbol {
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"NineNumber" ofType:@"plist"]];
    YYINineNumberModel *model = [YYINineNumberModel yyi_objectWithKeyValues:dataDict];
    return model;

}

+ (NSArray *)getSpecificSymbol {
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"SpecificSymbol" ofType:@"plist"]];
    NSArray *allArray = [YYISpecialSymbolTypeModel yyi_objectArrayWithKeyValuesArray:dataDict[@"data"]];
    return allArray;
}

+ (NSArray *)getEmojiSymbol {
    NSDictionary *dataDict = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"EmojiList" ofType:@"plist"]];
    NSArray *allArray = [YYIEmojiTypeModel yyi_objectArrayWithKeyValuesArray:dataDict[@"data"]];
    return allArray;
}
@end

