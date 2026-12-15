// The lock screen widget's "Video available", which Spotify shows for a track with a music video and an
// episode with a video, taken away: its two flags (in the flag tables of 9.1.90 and 9.2.4) forced off while
// the Lock screen page's switch is on. Spotify reads them as its lock screen feature loads, so the switch takes
// effect at the next launch. It beats an override from the All flags page, whose rows show them locked.
#import "Core/SGCore.h"
#import "Core/SGFlagForce.h"
#import "PlayerSettings.h"

static BOOL isVideoLabelFlag(NSString *key) {
    return [key isEqualToString:@"ios-feature-lockscreen.show_video_indicator_mv"] ||
           [key isEqualToString:@"ios-feature-lockscreen.show_video_indicator_podcasts"];
}

__attribute__((constructor)) static void hideLockScreenVideoLabel(void) {
    BOOL atLaunch = SGHidden(SGKeyHideLockScreenVideoLabel);
    SGRegisterFlagForcer(YES, ^id(NSString *key) {
        return atLaunch && isVideoLabelFlag(key) ? @NO : nil;
    }, ^id(NSString *key) {
        return SGHidden(SGKeyHideLockScreenVideoLabel) && isVideoLabelFlag(key) ? @NO : nil;
    });
}
