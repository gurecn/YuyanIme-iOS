//
//  YYIKeyboardFeedbackManager.m
//  Keyboard
//
//

#import "YYIKeyboardFeedbackManager.h"
#import <AVFoundation/AVFoundation.h>
#import "YYILocalStorageManager.h"

#import <UIKit/UIKit.h>

static YYIKeyboardFeedbackManager *manager;
@interface YYIKeyboardFeedbackManager () {
    
}
@property (nonatomic, strong) AVAudioPlayer *clickSound;
@end

@implementation YYIKeyboardFeedbackManager
+ (instancetype)share {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[YYIKeyboardFeedbackManager alloc] init];
    });
    return manager;
}


- (void)play {
    if (!_enable) {
        return;
    }
    self.clickSound.volume = [YYILocalStorageManager share].isKeyVolumeOn ?  [YYILocalStorageManager share].keyVolume : 0;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [self.clickSound play];
    });
}

- (AVAudioPlayer *)clickSound {
    if (!_clickSound) {
        NSURL *url = [[NSBundle mainBundle] URLForResource:@"1317" withExtension:@"caf"];
        NSError *error;
        _clickSound = [[AVAudioPlayer alloc] initWithContentsOfURL:url error:&error];
        _clickSound.volume = [YYILocalStorageManager share].isKeyVolumeOn ?  [YYILocalStorageManager share].keyVolume : 0;
        _clickSound.rate = 1;
        [_clickSound prepareToPlay];
    }
    return _clickSound;
}
@end
