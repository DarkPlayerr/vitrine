// The original player settings, with a pinned, entirely local example.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "PlayerSettings.h"
#import "Shared/SettingsPreview/ScreenPreview.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGLyricsClipPicture.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/Lyrics/Lyrics.h"

static UIView *stylePreview(NSInteger variant) {
    static NSCache<NSNumber *, UIImage *> *cache; static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSCache new]; cache.countLimit = 5; });
    UIImage *image = [cache objectForKey:@(variant)];
    if (!image) { image = SGLyricsClipPicture(variant, CGSizeMake(88, 88)); if (image) [cache setObject:image forKey:@(variant)]; }
    UIImageView *view = [[UIImageView alloc] initWithImage:image]; view.contentMode = UIViewContentModeScaleAspectFill;
    view.clipsToBounds = YES; view.layer.cornerRadius = 9; SGPreviewWidth(view, 88); SGPreviewHeight(view, 88);
    return view;
}
static UIView *lockPreview(NSInteger context, NSArray<SGModRow *> *rows) {
    UIColor *white = UIColor.whiteColor, *muted = SGPreviewSecondary();
    SGLockArtwork mode = SGLockScreenArtwork();
    if (mode < SGLockArtworkOff || mode > SGLockArtworkMotionLyrics) mode = SGLockArtworkOff;
    BOOL words = SGPreviewShown(rows, SGKeyLockScreenLyrics, NO);
    BOOL translated = words && SGPreviewShown(rows, SGKeyLockScreenTranslation, NO);
    BOOL artistInTitle = words && SGPreviewShown(rows, SGKeyLockScreenArtistInTitle, NO);
    BOOL star = mode != SGLockArtworkOff && SGPreviewShown(rows, SGKeyLockScreenStar, NO);
    UILabel *clock = SGPreviewLabel(@"9:41", 35, UIFontWeightSemibold, white);
    clock.textAlignment = NSTextAlignmentCenter;
    NSString *title = artistInTitle ? @"Paper Lanterns · The Quiet Harbor" : @"Paper Lanterns";
    UIView *art = SGPreviewArt(38, 1, @"moon.stars.fill");
    UILabel *name = SGPreviewLabel(title, 14, UIFontWeightSemibold, white);
    name.accessibilityIdentifier = SGKeyLockScreenArtistInTitle;
    UILabel *sub = SGPreviewLabel(words ? (translated ? @"Sobre el agua tranquila" : @"Across the quiet water") : @"The Quiet Harbor", 12, UIFontWeightRegular, muted);
    sub.accessibilityIdentifier = SGKeyLockScreenLyrics;
    UIStackView *track = SGPreviewStack(@[art, SGPreviewStack(@[name, sub], UILayoutConstraintAxisVertical, 3)], UILayoutConstraintAxisHorizontal, 8);
    track.alignment = UIStackViewAlignmentCenter;
    UIProgressView *progress = [UIProgressView new]; progress.progress = .38; progress.tintColor = white;
    UIStackView *controls = SGPreviewStack(@[SGPreviewIcon(@"backward.fill", white, 20), SGPreviewIcon(@"pause.fill", white, 26),
        SGPreviewIcon(@"forward.fill", white, 20)], UILayoutConstraintAxisHorizontal, 8);
    if (star) { UIImageView *icon = SGPreviewIcon(@"star.fill", UIColor.systemYellowColor, 19); icon.accessibilityIdentifier = SGKeyLockScreenStar; [controls addArrangedSubview:icon]; }
    controls.distribution = UIStackViewDistributionEqualSpacing;
    NSMutableArray *player = [NSMutableArray arrayWithObject:track];
    if (context == 0 && SGPreviewShown(rows, SGKeyHideLockScreenVideoLabel, YES)) {
        UILabel *video = SGPreviewLabel(SGL(@"Video available"), 11, UIFontWeightMedium, muted);
        video.accessibilityIdentifier = SGKeyHideLockScreenVideoLabel; [player addObject:video];
    }
    [player addObjectsFromArray:@[progress, controls]];
    UIStackView *card = SGPreviewStack(player, UILayoutConstraintAxisVertical, 8);
    card.layoutMarginsRelativeArrangement = YES; card.layoutMargins = UIEdgeInsetsMake(9, 12, 9, 12);
    card.backgroundColor = SGPreviewSurface(); card.layer.cornerRadius = 16;
    NSMutableArray *scene = [NSMutableArray arrayWithObject:clock];
    if (context == 1) {
        NSInteger style = SGInt(SGKeyLockScreenLyricsStyle, 0);
        NSInteger variant = mode == SGLockArtworkOff ? 0 : (style >= 0 && style < 5 ? style : 0);
        UIView *large = SGLockArtworkShowsLyrics(mode) ? stylePreview(variant) : SGPreviewArt(88, variant, mode == SGLockArtworkOff ? @"music.note" : @"moon.stars.fill");
        large.accessibilityIdentifier = SGKeyLockScreenLyricsStyle;
        UILabel *type = SGPreviewLabel(SGL(SGLockScreenArtworkSummary()), 12, UIFontWeightSemibold, white);
        NSArray *labels = SGLockArtworkShowsLyrics(mode) ? @[type, SGPreviewLabel(@"Across the quiet water", 13, UIFontWeightMedium, white)] : @[type];
        NSMutableArray *text = [labels mutableCopy];
        if (SGLockArtworkShowsLyrics(mode) && SGPreviewShown(rows, SGKeyLockScreenLyricsTranslation, NO))
            [text addObject:SGPreviewLabel(@"Sobre el agua tranquila", 11, UIFontWeightRegular, muted)];
        UIStackView *artRow = SGPreviewStack(@[large, SGPreviewStack(text, UILayoutConstraintAxisVertical, 5)], UILayoutConstraintAxisHorizontal, 12);
        artRow.alignment = UIStackViewAlignmentCenter;
        // A still representative sample, not the system's actual animation, cover or widget.
        [scene addObject:artRow];
        UIStackView *mini = SGPreviewStack(@[SGPreviewLabel(title, 12, UIFontWeightSemibold, white), SGPreviewIcon(star ? @"star.fill" : @"pause.fill", white, 19)], UILayoutConstraintAxisHorizontal, 8);
        if (star) mini.accessibilityIdentifier = SGKeyLockScreenStar;
        [scene addObject:mini];
    } else [scene addObject:card];
    return SGPreviewStack(scene, UILayoutConstraintAxisVertical, 10);
}

// Widget first: the line in place of the artist (on the Lyrics page too, the same switch) and Like and dislike,
// the one lock screen control a song gets, which the Artwork section's star takes the place of
// (Shared/AnimatedArtwork/LockScreenStar.x locks the flag off). Spotify's flags for podcasts, audiobooks and its
// own lock screen artwork stay on the All flags page: the Artwork section is the mod's.
UIViewController *SGLockScreenWidgetPage(void) {
    SGModRow *likes = SGFlagRow(@"Like and dislike buttons", @"ios-feature-lockscreen.like_dislike_enabled");
    SGModRow *video = SGFormerly(SGShownRow(@"“Video available” label", @"Spotify's label for a song or episode with a video", SGKeyHideLockScreenVideoLabel), @"Video available");
    // The star is there from iOS 26 on, so nothing locks the buttons below it.
    NSString *note = nil;
    if (@available(iOS 26.0, *)) note = @"Like and dislike buttons are off while Star button switches artwork and lyrics is on: the star takes their place.";
    return SGScreenPreviewPage(@"Lock screen", SGRestartNote, @[
        SGNotedSection(@"Player", @[SGLockScreenLyricsRow(), SGLockScreenArtistInTitleRow(), SGLockScreenTranslationRow(), likes, video], note),
        SGSection(@"Artwork", SGLockScreenMotionRows()),
    ], nil, @[@"Player", @"Artwork"], @[@0, @1], ^UIView *(NSInteger context, NSArray<SGModRow *> *rows) { return lockPreview(context, rows); });
}
