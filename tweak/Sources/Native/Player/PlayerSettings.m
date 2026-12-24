// The native player's settings: Spotify's own player screen and the parts of it to hide, and the queue
// and devices flags. The Player page that holds them is App/Pages.m's.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "NowPlaying.h"
#import "Shared/Flags/Flags.h"

NSArray<SGModSection *> *SGNativePlayerScreenSections(NSArray<SGModRow *> *shared) {
    return @[
        SGSection(@"Player screen", @[
            SGOptionRow(@"Artwork background", nil, SGKeyPlayerBackdrop),
            SGOptionRow(@"Glass header buttons", nil, SGKeyPlayer),
            SGFormerly(SGShownFlagRow(@"Canvas", @"ios-feature-canvas.canvas_enabled"), @"Disable Canvas"),
        ]),
        SGSection(@"On the player", [@[
            SGShownRow(@"Lyrics preview", nil, SGHideLyricsInline),
            SGShownRow(@"Shuffle", nil, SGHideShuffle),
            SGShownRow(@"Repeat", nil, SGHideRepeat),
            SGShownRow(@"Add to playlist", nil, SGHideAddTo),
            SGShownRow(@"Queue", nil, SGHideQueue),
            SGShownRow(@"Share", nil, SGHideShare),
            SGShownRow(@"Connect to a device", nil, SGHideConnect),
        ] arrayByAddingObjectsFromArray:shared]),
        SGSection(@"Cards below the player", @[
            SGShownRow(@"Lyrics", nil, SGHideLyricsCard),
            SGShownRow(@"About the artist", nil, SGHideAboutArtist),
            SGShownRow(@"Related videos", nil, SGHideRelatedVideos),
            SGShownRow(@"SongDNA", nil, SGHideSongDNA),
            SGShownRow(@"Live events", nil, SGHideLiveEvents),
            SGShownRow(@"Explore the artist", nil, SGHideExploreArtist),
            SGShownRow(@"Credits", nil, SGHideCredits),
            SGShownRow(@"Merch", nil, SGHideMerch),
            SGShownRow(@"Recommendations", nil, SGHideRecommendations),
        ]),
        SGNotedSection(@"Spotify's own", @[
            SGFlagRow(@"Sheet style player", @"ios-feature-nowplaying.sheet_style_npv"),
            SGFlagRow(@"Redesigned header", @"ios-feature-nowplaying.new_redesign_header_with_context_menu_enabled"),
            SGFlagRow(@"New progress slider", @"ios-feature-encoreexperiments.new_npv_slider_enabled"),
            SGFlagRow(@"Expand the sticky header on tap", @"ios-feature-nowplaying.expand_sticky_header_on_tap"),
        ], @"Off leaves it to Spotify."),
    ];
}

SGModRow *SGGlassLyricsRow(void) {
    return SGOptionRow(@"Glass lyrics", nil, SGKeyLyricsCard);
}

UIViewController *SGQueueSettingsPage(void) {
    return [[SGModPage alloc] initWithTitle:@"Queue & devices" intro:SGRestartNote sections:SGKnownFlags(@[
        SGSection(@"Bottom sheets", @[
            SGFlagRow(@"Queue as a bottom sheet", @"ios-feature-nowplaying.bottom_sheet_queue_enabled"),
            SGFlagRow(@"Connect as a bottom sheet", @"ios-feature-nowplaying-elements.enable_connect_bottom_sheet"),
            SGFlagRow(@"Connect sheet from the video switcher", @"ios-playbackcontrol-audiovideoswitcher-impl.enable_connect_bottom_sheet"),
        ]),
        SGSection(@"Queue", @[
            SGFlagRow(@"Queue flip transition", @"ios-feature-nowplaying.queue_flip_transition_enabled"),
            SGFlagRow(@"Play next in the context menu", @"ios-feature-queue.is_play_next_context_menu_enabled"),
            // Its name on 9.2.10; a build shows the row of the name its Spotify has.
            SGFlagRow(@"Play next in the context menu", @"ios-feature-queue.is_play_next_in_context_menus_enabled"),
        ]),
    ]) footer:@"Off leaves it to Spotify."];
}
