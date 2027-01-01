// What the settings pages' drawings of Spotify (Shared/SettingsPreview, Native/SettingsPreview, Redesigned/SettingsPreview)
// read of the tweak that a harness showing such a page does not compile: nothing plays, no shelf was seen. Weak, for a
// harness that compiles or stands in for some of it itself. harness/page-preview looks at the drawings themselves.
#import <UIKit/UIKit.h>
#import "Redesigned/Home/Home.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRGlassLook.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Shared/Player/SGLastTrack.h"

#define WEAK __attribute__((weak))

WEAK SGShownTrack *SGShownTrackNow(void) { return nil; }
WEAK void SGShownTrackArtwork(SGShownTrack *track, void (^done)(UIImage *image)) { done(nil); }
WEAK UIImage *SGPlaceholderArtwork(UIColor *tint) { return nil; }
WEAK UIColor *SGRAccentColor(void) { return nil; }
WEAK NSInteger SGRGlassStyle(void) { return 0; }
WEAK SGRSaveLook SGRSaveLookPicked(void) { return (SGRSaveLook)0; }
WEAK BOOL SGRBarSlim(UIWindow *window) { return YES; }
WEAK NSArray<NSString *> *SGRHomeShelvesSeen(void) { return @[]; }
WEAK NSString *SGRHomeShelfHideKey(NSString *identity) { return identity; }
WEAK NSString *SGRHomeTopPicksFrom(void) { return nil; }
WEAK UIImage *SGRLikedSongsPicture(NSInteger index, CGFloat side) { return nil; }
