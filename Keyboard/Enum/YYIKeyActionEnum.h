//
//  YYIKeyActionEnum.h
//  YYIKeyboard
//
//

#ifndef YYIKeyActionEnum_h
#define YYIKeyActionEnum_h
typedef NS_ENUM (NSUInteger, YYIKeyAction) {
    YYIKeyActionCharacter = 0,        //文字输入
    YYIKeyActionSpace = 1,            //空格

    YYIKeyActionDelete = 1001,        //删除
    YYIKeyActionSend = 1002,          //发送
    YYIKeyActionClear = 1003,         //清空
    YYIKeyActionBack = 1004,          //返回
    YYIKeyActionParticiple = 1005,    //分词
    
    YYIKeyActionNext = 2001,          //切换输入法
    YYIKeyActionShift = 2002,         //切换大小写
    YYIKeyActionToEn = 2003,          //切换至英文
    YYIKeyActionToZh = 2004,          //切换拼音全键
    YYIKeyActionToNineZh = 2005,      //切换拼音九键
    YYIKeyActionToSymbol = 2006,      //切换至符号
    YYIKeyActionToNum = 2007,         //切换至数字
    YYIKeyActionToDoublePinyin = 2008,//切换至双拼全键盘
    YYIKeyActionToLx17 = 2009,        //切换至乱序17
    YYIKeyActionToStroke = 2010,      //切换至笔画
};

#endif /* YYIKeyActionEnum_h */


