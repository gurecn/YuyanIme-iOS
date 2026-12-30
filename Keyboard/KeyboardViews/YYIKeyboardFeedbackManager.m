//
//  YYIKeyboardFeedbackManager.m
//  Keyboard
//
//

#import "YYIKeyboardFeedbackManager.h"
#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>
#import "YYILocalStorageManager.h"

static YYIKeyboardFeedbackManager *manager;

@interface YYIKeyboardFeedbackManager ()
@property (nonatomic, strong) NSArray *soundPlayers;
@property (nonatomic, strong) UIImpactFeedbackGenerator *systemHaptic;
@property (nonatomic, strong) UIImpactFeedbackGenerator *levelHaptic;
@property (nonatomic, strong) dispatch_queue_t soundQueue;
@property (nonatomic, assign) BOOL audioSessionConfigured;
@end

@implementation YYIKeyboardFeedbackManager

+ (instancetype)share {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[YYIKeyboardFeedbackManager alloc] init];
    });
    return manager;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _soundQueue = dispatch_queue_create("com.yuyan.keyboard.feedback.sound", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (void)play {
    [self playEffect:YYIKeySoundEffectStandard];
}

- (void)playEffect:(YYIKeySoundEffect)effect {
    if (!_enable) {
        return;
    }
    [self playSoundForEffect:effect];
    [self vibrate];
}

- (void)playSoundForEffect:(YYIKeySoundEffect)effect {
    YYILocalStorageManager *storage = [YYILocalStorageManager share];
    if (!storage.keyPressSoundEnable) {
        return;
    }
    NSInteger level = storage.keyPressSoundLevel;
    if (level <= 0) {
        return;
    }
    [self ensureMixableAudioSession];
    AVAudioPlayer *player = [self soundPlayerForEffect:effect];
    if (!player) {
        return;
    }
    float volume = level / 100.0f;
    dispatch_async(_soundQueue, ^{
        player.volume = volume;
        player.currentTime = 0;
        [player play];
    });
}

- (void)ensureMixableAudioSession {
    @synchronized (self) {
        if (_audioSessionConfigured) {
            return;
        }
        AVAudioSession *session = [AVAudioSession sharedInstance];
        NSError *error = nil;
        BOOL ok = [session setCategory:AVAudioSessionCategoryAmbient
                           withOptions:AVAudioSessionCategoryOptionMixWithOthers
                                 error:&error];
        if (ok) ok = [session setActive:YES error:&error];
        _audioSessionConfigured = ok;
        if (!ok) {
            NSLog(@"[YYIKeyboardFeedbackManager] configure mixable audio session failed: %@", error);
        }
    }
}

- (AVAudioPlayer *)soundPlayerForEffect:(YYIKeySoundEffect)effect {
    if (!_soundPlayers) {
        NSArray<NSString *> *names = @[
            @"keypress_standard",
            @"keypress_space",
            @"keypress_delete",
            @"keypress_return",
        ];
        NSMutableArray *players = [NSMutableArray arrayWithCapacity:names.count];
        for (NSString *name in names) {
            NSURL *url = [[NSBundle mainBundle] URLForResource:name withExtension:@"wav"];
            AVAudioPlayer *player = nil;
            if (url) {
                NSError *error = nil;
                player = [[AVAudioPlayer alloc] initWithContentsOfURL:url error:&error];
                if (player) {
                    player.rate = 1;
                    [player prepareToPlay];
                }
            }
            [players addObject:player ?: [NSNull null]];
        }
        _soundPlayers = players;
    }
    if (effect < 0 || effect >= (NSInteger)_soundPlayers.count) {
        return nil;
    }
    id player = _soundPlayers[effect];
    return [player isKindOfClass:[AVAudioPlayer class]] ? player : nil;
}

- (void)vibrate {
    YYILocalStorageManager *storage = [YYILocalStorageManager share];
    if (!storage.keyPressVibrationEnable) {
        return;
    }
    NSInteger level = storage.keyPressVibrationLevel;
    if (level == 1) {
        if (!_systemHaptic) {
            _systemHaptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        }
        [_systemHaptic prepare];
        [_systemHaptic impactOccurred];
        return;
    }
    static const CGFloat intensities[5] = {0.25, 0.42, 0.60, 0.80, 1.0};
    NSInteger index = MIN(MAX(level - 2, 0), 4);
    if (!_levelHaptic) {
        _levelHaptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleRigid];
    }
    [_levelHaptic prepare];
    [_levelHaptic impactOccurredWithIntensity:intensities[index]];
}

@end
