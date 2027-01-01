// The lock screen's settings under a drawing of it.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "PlayerSettings.h"
#import "Shared/SettingsPreview/PagePreview.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGLyricsClipPicture.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/Lyrics/Lyrics.h"

// A line's picture of the chosen style, which takes a blur and laid out text, so each is drawn once.
static UIImage *stylePicture(NSInteger variant) {
    static NSCache<NSNumber *, UIImage *> *cache;
    if (!cache) cache = [NSCache new];
    UIImage *image = [cache objectForKey:@(variant)];
    if (!image && (image = SGLyricsClipPicture(variant, CGSizeMake(268, 292)))) [cache setObject:image forKey:@(variant)];
    return image;
}

static NSString *stringOf(NSDate *date, NSString *template) {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.dateFormat = [NSDateFormatter dateFormatFromTemplate:template options:0 locale:NSLocale.currentLocale];
    return [formatter stringFromDate:date];
}

// The lock screen as iOS draws it, closer together than on a phone, so that the clock and the player are in one window.
static void drawLock(SGPreviewCanvas *page) {
    const CGFloat wide = SGPreviewPageWidth, tall = 438;
    UIColor *white = UIColor.whiteColor;
    SGLockArtwork mode = SGLockScreenArtwork();
    if (mode < SGLockArtworkOff || mode > SGLockArtworkMotionLyrics) mode = SGLockArtworkOff;
    BOOL full = mode != SGLockArtworkOff, lines = SGLockArtworkShowsLyrics(mode);
    page.pageColor = UIColor.blackColor;
    UIView *back = [page box:nil at:CGRectMake(0, 0, wide, tall) radius:0];
    back.clipsToBounds = YES;
    [page in:back draw:^{
        if (!full) {
            [page fade:@[SGColorRGB(0x1E3A5F), SGColorRGB(0x5B4B8A), SGColorRGB(0x1A1830)] at:back.bounds];
            return;
        }
        NSInteger style = SGInt(SGKeyLockScreenLyricsStyle, 0);
        UIView *art = lines ? [page picture:stylePicture(style >= 0 && style < 5 ? style : 0) at:back.bounds radius:0]
                            : [page cover:SGPreviewCoverRadicalOptimism at:back.bounds radius:0];
        if (!lines) [page move:art];
        if (lines && [page on:SGKeyLockScreenLyricsTranslation]) {
            UILabel *under = [page middle:[page note:@"Sobre el agua tranquila" at:CGRectMake(40, 206, wide - 80, 22) size:16]];
            [page mark:under as:SGKeyLockScreenLyricsTranslation];
        }
        [page fade:@[[UIColor colorWithWhite:0 alpha:0.35], UIColor.clearColor, [UIColor colorWithWhite:0 alpha:0.45]] at:back.bounds];
    }];
    [page gone:SGKeyLockScreenLyricsTranslation at:200];
    UIView *behind = [page box:nil at:CGRectMake(6, 6, wide - 12, 222) radius:0];
    for (NSString *key in @[SGKeyLockScreenArtwork, @"Full-screen artwork", @"Lyrics style", SGKeyLockScreenLyricsStyle]) [page mark:behind as:key];

    NSDate *now = [NSDate date];
    UILabel *date = [page middle:[page text:stringOf(now, @"EEEEdMMMM") at:CGRectMake(40, 24, wide - 80, 26) size:20 bold:YES]];
    date.font = [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold];
    NSString *hours = [stringOf(now, @"jmm") stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789:."].invertedSet];
    UILabel *clock = [page middle:[page text:hours at:CGRectMake(30, 46, wide - 60, 108) size:96 bold:YES]];
    clock.font = [UIFont systemFontOfSize:96 weight:UIFontWeightMedium];
    clock.textColor = [white colorWithAlphaComponent:0.92];

    BOOL words = [page on:SGKeyLockScreenLyrics], star = full && [page on:SGKeyLockScreenStar];
    BOOL video = [page on:SGKeyHideLockScreenVideoLabel], likes = !star && [page on:@"ios-feature-lockscreen.like_dislike_enabled"];
    UIView *player = [page glassAt:CGRectMake(12, 236, wide - 24, 190) radius:32];
    [page in:player draw:^{
        CGFloat across = wide - 24;
        [page cover:SGPreviewCoverRadicalOptimism at:CGRectMake(18, 18, 56, 56) radius:10];
        BOOL joined = words && [page on:SGKeyLockScreenArtistInTitle];
        CGFloat room = across - 88 - 60;
        UILabel *title = [page text:joined ? @"Houdini · Dua Lipa" : @"Houdini" at:CGRectMake(88, video ? 14 : 24, room, 22) size:17 bold:YES];
        title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
        [page mark:title as:SGKeyLockScreenArtistInTitle];
        UILabel *line = [page note:!words ? @"Dua Lipa" : [page on:SGKeyLockScreenTranslation] ? @"Sobre el agua tranquila" : @"Across the quiet water"
                                at:CGRectMake(88, video ? 36 : 47, room, 20) size:15];
        line.font = [UIFont systemFontOfSize:15];
        for (NSString *key in @[SGKeyLockScreenLyrics, SGKeyLockScreenTranslation]) [page mark:line as:key];
        if (video) {
            UILabel *label = [page note:SGL(@"Video available") at:CGRectMake(88, 57, room, 16) size:12];
            [page mark:label as:SGKeyHideLockScreenVideoLabel];
        }
        if (star) [page mark:[page symbol:@"star.fill" at:CGRectMake(across - 58, 24, 44, 44) size:20 color:white] as:SGKeyLockScreenStar];
        [page unmirrored:^{
            [page box:[white colorWithAlphaComponent:0.25] at:CGRectMake(62, 97, across - 124, 6) radius:3];
            [page box:white at:CGRectMake(62, 97, (across - 124) * 0.34, 6) radius:3];
            [page note:@"1:12" at:CGRectMake(18, 91, 40, 18) size:12];
            [page note:@"-2:18" at:CGRectMake(across - 54, 91, 44, 18) size:12];
            CGFloat middle = across / 2;
            [page symbol:@"backward.fill" at:CGRectMake(middle - 102, 126, 48, 48) size:26 color:white];
            [page symbol:@"pause.fill" at:CGRectMake(middle - 24, 126, 48, 48) size:34 color:white];
            [page symbol:@"forward.fill" at:CGRectMake(middle + 54, 126, 48, 48) size:26 color:white];
        }];
        if (likes) {
            UIView *pair = [page box:nil at:CGRectMake(18, 126, across - 36, 48) radius:0];
            [page in:pair draw:^{
                [page symbol:@"hand.thumbsdown" at:CGRectMake(0, 0, 44, 48) size:21 color:white];
                [page symbol:@"hand.thumbsup" at:CGRectMake(across - 80, 0, 44, 48) size:21 color:white];
            }];
            [page mark:pair as:@"ios-feature-lockscreen.like_dislike_enabled"];
        } else {
            [page symbol:@"airplayaudio" at:CGRectMake(across - 62, 126, 44, 48) size:21 color:white];
        }
    }];
    for (NSString *key in @[SGKeyHideLockScreenVideoLabel, SGKeyLockScreenStar, @"ios-feature-lockscreen.like_dislike_enabled"]) [page gone:key at:236];
    page.y = tall;
}

// Widget first: the line in place of the artist and Like and dislike,
// the one lock screen control a song gets, which the Artwork section's star takes the place of
// (Shared/AnimatedArtwork/LockScreenStar.x locks the flag off). Spotify's flags for podcasts, audiobooks and its
// own lock screen artwork stay on the All flags page: the Artwork section is the mod's.
UIViewController *SGLockScreenWidgetPage(void) {
    SGModRow *likes = SGFlagRow(@"Like and dislike buttons", @"ios-feature-lockscreen.like_dislike_enabled");
    SGModRow *video = SGFormerly(SGShownRow(@"“Video available” label", @"Spotify's label for a song or episode with a video", SGKeyHideLockScreenVideoLabel), @"Video available");
    // The star is there from iOS 26 on, so nothing locks the buttons below it.
    NSString *note = nil;
    if (@available(iOS 26.0, *)) note = @"Like and dislike buttons are off while Star button switches artwork and lyrics is on: the star takes their place.";
    SGPreviewPage *page = (SGPreviewPage *)SGPageWithPreview(@"Lock screen", SGRestartNote, @[
        SGNotedSection(@"Player", @[SGLockScreenLyricsRow(), SGLockScreenArtistInTitleRow(), SGLockScreenTranslationRow(), likes, video], note),
        SGSection(@"Artwork", SGLockScreenMotionRows()),
    ], nil, ^(SGPreviewCanvas *canvas) { drawLock(canvas); });
    page.tallest = 400;
    return page;
}
