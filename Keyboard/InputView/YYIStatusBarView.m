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
@property (weak, nonatomic) IBOutlet UIView *topLineView;
@property (weak, nonatomic) IBOutlet UIView *bottomLineView;
@end

@implementation YYIStatusBarView

- (void)awakeFromNib {
    [super awakeFromNib];
    _topLineView.hidden = YES;
    _bottomLineView.hidden = YES;
}

- (void)updatePreViewText:(NSString *)previewText underLineRange:(NSRange)underLineRange{
    _inputPreviewView.content = previewText;
    _inputPreviewView.underLineRange = underLineRange;
}

@end
