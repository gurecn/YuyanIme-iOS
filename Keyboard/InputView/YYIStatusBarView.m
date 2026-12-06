//
//  YYIStatusBarView.m
//  Keyboard
//
//

#import "YYIStatusBarView.h"
#import "YYIInputPreviewView.h"

@interface YYIStatusBarView ()
/// 输入预览
@property (weak, nonatomic) IBOutlet YYIInputPreviewView *inputPreviewView;
@end

@implementation YYIStatusBarView

- (void)updatePreViewText:(NSString *)previewText underLineRange:(NSRange)underLineRange{
    _inputPreviewView.content = previewText;
    _inputPreviewView.underLineRange = underLineRange;
}

@end
