// What the Logos files and the rest of the redesign hold for these pages, stood in for: nothing plays, no bar runs, and
// the accents and the glass are as a fresh install reads them.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Native/Appearance/Appearance.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRGlassLook.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRRepaint.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Library/Library.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Shared/Gestures/TapActions.h"
#import "Shared/Haptics/SGHapticRelay.h"
#import "Shared/Navigation/Links.h"
#import "Shared/Navigation/TabIcons.h"
#import "Shared/Player/SGLastTrack.h"

NSInteger SGAccentRGB(void) { NSInteger rgb = SGInt(SGKeyAccent, -1); return rgb < 0 ? SGSpotifyGreen : rgb; }
NSInteger SGRAccentRGB(void) { NSInteger rgb = SGInt(SGRKeyAccent, SGRDefaultAccent); return rgb < 0 ? SGSpotifyGreen : rgb; }
UIColor *SGRAccentColor(void) { return SGColorRGB(SGRAccentRGB()); }
NSInteger SGRGlassStyle(void) { return SGInt(SGRKeyGlassStyle, 0) == 1 ? 1 : 0; }
SGRSaveLook SGRSaveLookPicked(void) { return (SGRSaveLook)SGInt(SGRKeySaveLook, 0); }

NSArray<SGModSection *> *SGKnownFlags(NSArray<SGModSection *> *sections) { return sections; }
SGShownTrack *SGShownTrackNow(void) { return nil; }
void SGShownTrackArtwork(SGShownTrack *track, void (^done)(UIImage *image)) { done(nil); }
UIImage *SGPlaceholderArtwork(UIColor *tint) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(48, 48)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [tint setFill];
        UIRectFill(context.format.bounds);
    }];
}

// Home's shelves, as one account has seen them.
NSArray<NSString *> *SGRHomeShelvesSeen(void) { return @[@"Made for you", @"Jump back in", @"Your top mixes"]; }
NSString *SGRHomeShelfHideKey(NSString *identity) { return [@"spotifyglass.redesign.home.hide.shelf." stringByAppendingString:identity]; }
NSString *SGRHomeTopPicksFrom(void) { return nil; }
SGModRow *SGRHomeTopPicksRow(void) {
    SGModRow *row = SGOptionRow(@"Top picks", nil, SGRKeyHomeTopPicks);
    row.defaultOn = YES;
    return row;
}

// Liked Songs (PlaylistLiked.x): one of its color pairs.
UIImage *SGRLikedSongsPicture(NSInteger index, CGFloat side) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        NSArray *colors = @[(id)SGColorRGB(index ? 0xB4235A : 0x4A2BD0).CGColor, (id)SGColorRGB(0x9CC9C0).CGColor];
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGGradientRef fade = CGGradientCreateWithColors(space, (CFArrayRef)colors, NULL);
        CGContextDrawLinearGradient(context.CGContext, fade, CGPointZero, CGPointMake(side, side), 0);
        CGGradientRelease(fade);
        CGColorSpaceRelease(space);
        UIImage *heart = [[UIImage systemImageNamed:@"heart.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:side * 0.4]]
                          imageWithTintColor:UIColor.whiteColor renderingMode:UIImageRenderingModeAlwaysOriginal];
        [heart drawAtPoint:CGPointMake((side - heart.size.width) / 2, (side - heart.size.height) / 2)];
    }];
}
UIImage *SGRLikedSongsCover(void) { return SGRLikedSongsPicture(0, 300); }
void SGRLikedSongsCoverChanged(void) {}
void SGRLikedCoversChanged(UIImage *before, UIImage *now) {}
BOOL SGRLibraryPinnedRowAvailable(void) { return YES; }

// The bars.
void SGRefreshTabBar(void) {}
void SGRRefreshTabBar(void) {}
void SGRRefreshNowPlayingBar(void) {}
void SGRNowPlayingBarFollowTabBar(void) {}
void SGRSetTabBarMinimized(BOOL minimized, BOOL animated) {}
void SGRSetTabBarScrollSquish(CGFloat progress, BOOL animated) {}
void SGRUIKitTabBarMinimizeChanged(void) {}
BOOL SGRUIKitTabBarOn(void) { return NO; }
BOOL SGRSystemTabBarOn(void) { return NO; }
BOOL SGRSystemTabBarAvailable(void) { return NO; }
BOOL SGRLegacyTabBarOn(void) { return NO; }
BOOL SGRLegacyGroupsShortTabs(NSUInteger count) { return NO; }
BOOL SGRBarSlim(UIWindow *window) { return YES; }
BOOL SGRBarCompactByDefault(UIWindow *window) { return YES; }
@class SGRLook;
SGRLook *SGRLookNow(void) { return nil; }
void SGRShrinkTabTitles(UIView *bar) {}
UIImage *SGRNavbarGlyph(NSDictionary *entry, BOOL active) {
    if (!entry[SGRNavbarURI]) {
        NSString *name = @{@"Home": @"house", @"Search": @"magnifyingglass", @"Your Library": @"books.vertical", @"Create": @"plus"}[entry[SGRNavbarID]];
        return name ? [UIImage systemImageNamed:active && ![name isEqualToString:@"plus"] ? [name stringByAppendingString:@".fill"] : name] : nil;
    }
    UIView *icon = SGTabIconView(entry[SGRNavbarIcon], [entry[SGRNavbarIconSet] isEqual:SGTabIconSetSymbols], UIColor.whiteColor);
    return [icon isKindOfClass:UIImageView.class] ? ((UIImageView *)icon).image : nil;
}

// What the Kit's glass asks the rest of the redesign for.
void SGRHoldClear(UIView *view) {}
void SGRSetSheetPaintRoot(UIView *root) {}
BOOL SGRSetTemporaryAlphaGuard(UIView *view, BOOL (^guard)(void)) { return NO; }
BOOL SGRWatchLayout(UIView *view, void (^laidOut)(UIView *view)) { return NO; }

// What the rows tell of a write, and the add-on, which offers nothing.
void SGKaraokeReaderWillChange(void) {}
void SGLockScreenStarWillChange(void) {}
SGModRow *SGMotionSourcesRow(void) { return SGStatRow(@"Sources", ^NSString *{ return @"Canvas, Apple Music"; }); }
void SGHapticAddonExplain(NSString *feature) {}
BOOL SGHapticAddonOutdated(void) { return NO; }
void SGHapticAddonShareSoon(void) {}
BOOL SGHapticEverywhereOffered(void) { return NO; }
BOOL SGHapticRelayAvailable(void) { return NO; }
void SGHapticRelaySendLockArt(void) {}

// Double tap and hold, and Add a tab's addresses.
BOOL SGVitrineDJOn(void) { return NO; }
void SGTapActionsChanged(void) {}
void SGTapPerform(NSString *place, SGTapKind kind) {}
NSURL *SGSpotifyURIFromText(NSString *text) { return nil; }
SGLinkRoute SGSpotifyURIRoute(NSURL *uri, NSString **via) { return 0; }
