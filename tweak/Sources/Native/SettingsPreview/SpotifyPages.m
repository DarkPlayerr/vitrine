#import "SpotifyPages.h"
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Native/Home/Home.h"
#import "Native/Playlist/Playlist.h"
#import "Native/Album/Album.h"
#import "Native/Artist/Artist.h"
#import "Native/NowPlayingBar/NowPlayingBar.h"
#import "Native/Player/NowPlaying.h"
#import "Native/Appearance/Appearance.h"
#import "Shared/Navigation/TabIcons.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/Flags/Flags.h"
#import "Shared/LyricsSources/LyricsSources.h"

static const CGFloat kWide = 402, kSide = 16, kText = kWide - 2 * kSide;

static UIColor *ground(void) { return SGColorRGB(0x121212); }
static UIColor *tile(void) { return SGColorRGB(0x2A2A2A); }
static UIColor *dim(void) { return SGColorRGB(0xB3B3B3); }
static UIColor *white(CGFloat alpha) { return [UIColor colorWithWhite:1 alpha:alpha]; }

#pragma mark - what the pages share

// A row of a list: its cover (nil for none), two lines and the ⋯.
static UIView *row(SGPreviewCanvas *page, UIView *(^art)(CGRect), CGFloat side, NSString *title, NSString *under, BOOL more) {
    CGFloat height = MAX(56, side + 16);
    UIView *line = [page box:nil at:CGRectMake(0, page.y, kWide, height) radius:0];
    [page in:line draw:^{
        CGFloat x = kSide, top = (height - 38) / 2;
        if (art) {
            art(CGRectMake(kSide, (height - side) / 2, side, side));
            x += side + 12;
        }
        CGFloat wide = kWide - x - (more ? 56 : kSide);
        [page text:title at:CGRectMake(x, top, wide, 20) size:16 bold:NO];
        [page note:under at:CGRectMake(x, top + 21, wide, 17) size:13].textColor = dim();
        if (more) [page symbol:@"ellipsis" at:CGRectMake(kWide - 44, 0, 28, height) size:17 color:dim()];
    }];
    page.y += height;
    return line;
}

static UIView *heading(SGPreviewCanvas *page, NSString *title) {
    page.y += 24;
    UIView *label = [page text:title at:CGRectMake(kSide, page.y, kText, 28) size:22 bold:YES];
    page.y += 40;
    return label;
}

typedef void (^SGCard)(NSInteger index, CGRect frame);

// A heading over cards that run off the page, or the place where they would stand.
static void shelf(SGPreviewCanvas *page, NSString *key, CGSize card, CGFloat words, SGCard draw) {
    if (![page on:key]) {
        [page gone:key at:page.y];
        return;
    }
    UIView *box = [page box:nil at:CGRectMake(0, page.y, kWide, 64 + card.height + words) radius:0];
    CGFloat after = page.y + 64 + card.height + words;
    page.y = 0;
    [page in:box draw:^{
        heading(page, [page nameOf:key]);
        for (NSInteger i = 0; kSide + i * (card.width + 12) < kWide; i++) draw(i, CGRectMake(kSide + i * (card.width + 12), page.y, card.width, card.height));
    }];
    page.y = after;
    [page mark:box as:key];
}

static void words(SGPreviewCanvas *page, CGRect under, NSString *title, NSString *line) {
    [page text:title at:CGRectMake(under.origin.x, CGRectGetMaxY(under) + 8, under.size.width, 18) size:13 bold:NO].adjustsFontSizeToFitWidth = NO;   // cut at its end, as Spotify does
    if (line) [page note:line at:CGRectMake(under.origin.x, CGRectGetMaxY(under) + 26, under.size.width, 16) size:12].textColor = dim();
}

static void back(SGPreviewCanvas *page) {
    [page symbol:@"arrow.backward" at:CGRectMake(8, 58, 44, 44) size:20 color:UIColor.whiteColor];
}

// The cover's color fading into the page, or the cover itself, blurred, when that is asked for.
static void field(SGPreviewCanvas *page, NSString *key, SGPreviewCover cover, NSInteger color, CGFloat height) {
    page.pageColor = ground();
    CGRect frame = CGRectMake(0, 0, kWide, height);
    if (![page on:key]) {
        [page fade:@[SGColorRGB(color), ground()] at:frame];
        [page gone:key at:0];
        return;
    }
    UIView *back = [page box:nil at:frame radius:0];
    back.clipsToBounds = YES;
    [page in:back draw:^{
        [page cover:cover at:CGRectMake(-70, -60, kWide + 140, kWide + 140) radius:0];
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
        blur.frame = back.bounds;
        [back addSubview:blur];
        [page fade:@[[ground() colorWithAlphaComponent:0.1], ground()] at:back.bounds];
    }];
    [page mark:back as:key];
}

// A row of bare glyphs from the leading edge, each there or not.
static CGFloat actions(SGPreviewCanvas *page, CGFloat x, CGFloat y, NSArray<NSArray *> *glyphs) {
    for (NSArray *glyph in glyphs) {
        NSString *key = glyph[0];
        if (![page on:key]) {
            [page gone:key at:y];
            continue;
        }
        [page mark:[page symbol:glyph[1] at:CGRectMake(x, y, 40, 48) size:21 color:dim()] as:key];
        x += 42;
    }
    return x;
}

// The small moving cover that opens Spotify's video deck.
static CGFloat deck(SGPreviewCanvas *page, NSString *key, SGPreviewCover cover, CGFloat y) {
    if (![page on:key]) {
        [page gone:key at:y];
        return kSide - 8;
    }
    UIView *frame = [page box:nil at:CGRectMake(kSide, y + 2, 34, 44) radius:6];
    frame.layer.borderWidth = 1.5;
    frame.layer.borderColor = white(0.7).CGColor;
    [page in:frame draw:^{ [page move:[page cover:cover at:CGRectMake(3, 3, 28, 38) radius:4]]; }];
    [page mark:frame as:key];
    return kSide + 42;
}

static void play(SGPreviewCanvas *page, CGFloat y) {
    [page disc:@"play.fill" at:CGRectMake(kWide - kSide - 48, y, 48, 48) size:20 color:UIColor.blackColor fill:SGAccentFill()];
}

#pragma mark - Home and Library

void SGDrawHome(SGPreviewCanvas *page) {
    page.opensAt = 46;
    page.pageColor = ground();
    if ([page on:SGKeyHomeGradient]) {
        UIColor *top = SGColorRGB(SGHomeWashColor());
        UIView *wash = [page fade:@[top, top, [top colorWithAlphaComponent:0]] at:CGRectMake(0, 0, kWide, SGHomeWashHeight(874))];
        ((CAGradientLayer *)wash.layer).locations = @[@0, @0.13, @1];
        // The whole of it is too tall to ring: its top, where the color is.
        UIView *part = [page box:nil at:CGRectMake(4, 4, kWide - 8, 230) radius:0];
        for (NSString *key in @[SGKeyHomeGradient, @"Color", SGHomeChoiceKey(SGHomeChoiceTint), SGHomeChoiceKey(SGHomeChoiceStrength),
                                SGHomeChoiceKey(SGHomeChoiceHeight), @"Strength", @"Height"]) [page mark:part as:key];
    } else {
        [page gone:SGKeyHomeGradient at:0];
    }
    [page cover:SGPreviewCoverArtist at:CGRectMake(kSide, 62, 32, 32) radius:16];
    if ([page on:SGHideHomePills]) {
        UIView *pills = [page box:nil at:CGRectMake(56, 58, kWide - 56, 40) radius:0];
        [page in:pills draw:^{
            CGFloat x = 0;
            for (NSString *name in @[@"All", @"Music", @"Podcasts", @"Audiobooks"]) {
                BOOL chosen = x == 0;
                x += [page chip:SGL(name) at:CGPointMake(x, 4) height:32 fill:chosen ? SGAccentFill() : tile() ink:chosen ? UIColor.blackColor : UIColor.whiteColor].bounds.size.width + 8;
            }
        }];
        [page mark:pills as:SGHideHomePills];
    } else {
        [page gone:SGHideHomePills at:58];
    }
    page.y = 112;
    if ([page on:SGHideHomeShortcuts]) {
        UIView *grid = [page box:nil at:CGRectMake(kSide, page.y, kText, 4 * 56 - 8) radius:0];
        NSArray<NSString *> *names = @[SGL(@"Liked Songs"), @"Starboy", @"Late Night Drive", @"Dua Lipa", @"After Hours", @"Radical Optimism", @"Beauty Behind the Madness", SGL(@"DJ")];
        [page in:grid draw:^{
            CGFloat wide = (kText - 8) / 2;
            for (NSInteger i = 0; i < 8; i++) {
                UIView *card = [page box:[white(1) colorWithAlphaComponent:0.1] at:CGRectMake(i % 2 * (wide + 8), i / 2 * 56, wide, 48) radius:4];
                [page in:card draw:^{
                    CGRect art = CGRectMake(0, 0, 48, 48);
                    if (i == 0) [page blank:@"heart.fill" color:0x5B3FD6 at:art radius:0];
                    else if (i == 7) [page blank:@"dot.radiowaves.left.and.right" color:0x1B57C9 at:art radius:0];
                    else [page cover:(SGPreviewCover[]){0, SGPreviewCoverStarboy, SGPreviewCoverMosaic, SGPreviewCoverArtist, SGPreviewCoverAfterHours,
                                                         SGPreviewCoverRadicalOptimism, SGPreviewCoverBeauty}[i] at:art radius:0];
                    UILabel *name = [page text:names[(NSUInteger)i] at:CGRectMake(56, 4, wide - 64, 40) size:13 bold:YES];
                    name.numberOfLines = 2;
                }];
            }
        }];
        [page mark:grid as:SGHideHomeShortcuts];
        page.y += 4 * 56;
    } else {
        [page gone:SGHideHomeShortcuts at:page.y];
    }
    if ([page on:SGHideHomePromo]) {
        page.y += 16;
        UIView *promo = [page box:tile() at:CGRectMake(kSide, page.y, kText, 132) radius:8];
        [page in:promo draw:^{
            [page cover:SGPreviewCoverRadicalOptimism at:CGRectMake(0, 0, 132, 132) radius:0];
            [page note:@"Dua Lipa" at:CGRectMake(148, 18, kText - 164, 16) size:12];
            [page text:@"Radical Optimism" at:CGRectMake(148, 36, kText - 164, 22) size:17 bold:YES];
            [page symbol:@"plus.circle" at:CGRectMake(140, 84, 40, 32) size:21 color:dim()];
            [page disc:@"play.fill" at:CGRectMake(kText - 48, 84, 32, 32) size:13 color:UIColor.blackColor fill:UIColor.whiteColor];
        }];
        [page mark:promo as:SGHideHomePromo];
        page.y += 132;
    } else {
        [page gone:SGHideHomePromo at:page.y];
    }
    heading(page, SGL(@"Recently played"));
    SGPreviewCover recent[] = {SGPreviewCoverBeauty, SGPreviewCoverStarboy, SGPreviewCoverRadicalOptimism};
    NSArray<NSString *> *albums = @[@"Beauty Behind the Madness", @"Starboy", @"Radical Optimism"];
    for (NSInteger i = 0; i < 3; i++) {
        CGRect card = CGRectMake(kSide + i * 160, page.y, 148, 148);
        [page cover:recent[i] at:card radius:4];
        words(page, card, albums[(NSUInteger)i], nil);
    }
    page.y += 148 + 32;
    if ([page on:SGHideHomePreviews]) {
        page.y += 20;
        UIView *card = [page box:SGColorRGB(0x5A1712) at:CGRectMake(kSide, page.y, kText, 250) radius:12];
        [page in:card draw:^{
            [page cover:SGPreviewCoverAfterHours at:CGRectMake(16, 16, 48, 48) radius:4];
            [page text:@"After Hours" at:CGRectMake(76, 20, 220, 20) size:16 bold:YES];
            [page note:[NSString stringWithFormat:@"%@ • The Weeknd", SGL(@"Album")] at:CGRectMake(76, 41, 220, 18) size:13];
            [page move:[page cover:SGPreviewCoverAfterHours at:CGRectMake(16, 78, kText - 32, 108) radius:8]];
            [page chip:SGL(@"Preview") at:CGPointMake(16, 202) height:32 fill:[UIColor colorWithWhite:0 alpha:0.35] ink:UIColor.whiteColor];
            [page symbol:@"plus.circle" at:CGRectMake(kText - 100, 198, 40, 40) size:22 color:UIColor.whiteColor];
            [page disc:@"play.fill" at:CGRectMake(kText - 52, 200, 36, 36) size:15 color:UIColor.blackColor fill:UIColor.whiteColor];
        }];
        [page mark:card as:SGHideHomePreviews];
        page.y += 250;
    } else {
        [page gone:SGHideHomePreviews at:page.y];
    }
    page.y += 24;
}

#define kLibrary(name) @"ios-feature-yourlibaryx." name

void SGDrawLibrary(SGPreviewCanvas *page) {
    page.opensAt = 46;
    page.pageColor = ground();
    [page cover:SGPreviewCoverArtist at:CGRectMake(kSide, 62, 32, 32) radius:16];
    [page text:SGL(@"Library") at:CGRectMake(58, 62, 200, 32) size:24 bold:YES];
    [page symbol:@"magnifyingglass" at:CGRectMake(kWide - 96, 58, 40, 40) size:20 color:UIColor.whiteColor];
    [page symbol:@"plus" at:CGRectMake(kWide - 52, 58, 40, 40) size:21 color:UIColor.whiteColor];
    CGFloat x = kSide;
    for (NSString *name in @[@"Playlists", @"Albums", @"Artists", @"Downloaded"])
        x += [page chip:SGL(name) at:CGPointMake(x, 110) height:32 fill:tile() ink:UIColor.whiteColor].bounds.size.width + 8;
    page.y = 154;
    NSString *recents = kLibrary(@"recents_enabled"), *order = kLibrary(@"recents_sort_order_enabled");
    UIView *sort = [page box:nil at:CGRectMake(8, page.y, 200, 36) radius:0];
    [page in:sort draw:^{
        [page symbol:@"arrow.up.arrow.down" at:CGRectMake(8, 0, 20, 36) size:13 color:UIColor.whiteColor];
        [page text:SGL(@"Recents") at:CGRectMake(36, 0, 160, 36) size:13 bold:NO];
    }];
    for (NSString *key in @[recents, order]) [page mark:sort as:key];
    [page symbol:@"square.grid.2x2" at:CGRectMake(kWide - 44, page.y, 28, 36) size:16 color:UIColor.whiteColor];
    page.y += 40;

    // Denser rows are shorter, with smaller covers.
    NSString *dense = kLibrary(@"denser_rows_enabled");
    CGFloat side = [page on:dense] ? 48 : 64, top = page.y;
    NSString *playlist = SGL(@"Playlist"), *album = SGL(@"Album"), *artist = SGL(@"Artist");
    UIView *(^cover)(SGPreviewCover, CGRect) = ^UIView *(SGPreviewCover cover, CGRect at) { return [page cover:cover at:at radius:cover == SGPreviewCoverArtist ? at.size.width / 2 : 4]; };
    row(page, ^UIView *(CGRect at) { return [page blank:@"heart.fill" color:0x5B3FD6 at:at radius:4]; }, side, SGL(@"Liked Songs"), playlist, NO);
    UIView *byUpdate = row(page, ^UIView *(CGRect at) { return cover(SGPreviewCoverMosaic, at); }, side, @"Late Night Drive", playlist, NO);
    UIView *singer = row(page, ^UIView *(CGRect at) { return cover(SGPreviewCoverArtist, at); }, side, @"Dua Lipa", artist, NO);
    row(page, ^UIView *(CGRect at) { return cover(SGPreviewCoverStarboy, at); }, side, @"Starboy", [album stringByAppendingString:@" • The Weeknd"], NO);
    row(page, ^UIView *(CGRect at) { return cover(SGPreviewCoverRadicalOptimism, at); }, side, @"Radical Optimism", [album stringByAppendingString:@" • Dua Lipa"], NO);
    row(page, ^UIView *(CGRect at) { return cover(SGPreviewCoverAfterHours, at); }, side, @"After Hours", [album stringByAppendingString:@" • The Weeknd"], NO);
    row(page, ^UIView *(CGRect at) { return cover(SGPreviewCoverBeauty, at); }, side, @"Beauty Behind the Madness", [album stringByAppendingString:@" • The Weeknd"], NO);
    [page mark:[page box:nil at:CGRectMake(4, top, kWide - 8, 3 * (side + 16)) radius:0] as:dense];
    [page mark:byUpdate as:kLibrary(@"recently_updated_playlists_sort_enabled")];
    [page mark:singer as:kLibrary(@"recently_updated_artists_sort_enabled")];
    page.y += 16;
}

#pragma mark - a playlist

void SGDrawPlaylist(SGPreviewCanvas *page) {
    page.opensAt = 270;
    field(page, SGKeyPlaylistBackdrop, SGPreviewCoverMosaic, 0x6B2A3A, 560);
    back(page);
    page.y = 106;
    if ([page on:SGHidePlaylistFind]) {
        UIView *find = [page box:nil at:CGRectMake(8, page.y - 4, kWide - 16, 44) radius:0];
        [page in:find draw:^{
            UIView *bar = [page box:white(0.14) at:CGRectMake(8, 4, kText - 52, 36) radius:6];
            [page in:bar draw:^{
                [page symbol:@"magnifyingglass" at:CGRectMake(8, 0, 24, 36) size:15 color:UIColor.whiteColor];
                [page text:SGL(@"Search") at:CGRectMake(40, 0, 200, 36) size:14 bold:YES];
            }];
            [page disc:@"arrow.up.arrow.down" at:CGRectMake(kText - 36, 4, 44, 36) size:14 color:UIColor.whiteColor fill:white(0.14)].layer.cornerRadius = 6;
        }];
        [page mark:find as:SGHidePlaylistFind];
        page.y += 52;
    } else {
        [page gone:SGHidePlaylistFind at:page.y];
    }
    if ([page on:SGHidePlaylistArtwork]) {
        [page mark:[page cover:SGPreviewCoverMosaic at:CGRectMake((kWide - 236) / 2, page.y, 236, 236) radius:6] as:SGHidePlaylistArtwork];
        page.y += 236 + 20;
    } else {
        [page gone:SGHidePlaylistArtwork at:page.y];
    }
    [page text:@"Late Night Drive" at:CGRectMake(kSide, page.y, kText, 30) size:24 bold:YES];
    page.y += 36;
    if ([page on:SGHidePlaylistDescription]) {
        UIView *note = [page note:@"Windows down, city lights." at:CGRectMake(kSide, page.y, kText, 20) size:14];
        ((UILabel *)note).textColor = dim();
        [page mark:note as:SGHidePlaylistDescription];
        page.y += 28;
    } else {
        [page gone:SGHidePlaylistDescription at:page.y];
    }
    if ([page on:SGHidePlaylistCreator]) {
        UIView *by = [page box:nil at:CGRectMake(kSide, page.y, 240, 24) radius:0];
        [page in:by draw:^{
            [page disc:@"person.fill" at:CGRectMake(0, 0, 24, 24) size:11 color:UIColor.whiteColor fill:SGColorRGB(0x3E6E8E)];
            [page disc:@"person.fill" at:CGRectMake(16, 0, 24, 24) size:11 color:UIColor.whiteColor fill:SGColorRGB(0x8E5A3E)];
            [page text:@"Alex, Sam" at:CGRectMake(48, 0, 190, 24) size:13 bold:YES];
        }];
        [page mark:by as:SGHidePlaylistCreator];
        page.y += 32;
    } else {
        [page gone:SGHidePlaylistCreator at:page.y];
    }
    if ([page on:SGHidePlaylistLength]) {
        UIView *length = [page box:nil at:CGRectMake(kSide, page.y, 200, 20) radius:0];
        [page in:length draw:^{
            [page symbol:@"globe" at:CGRectMake(0, 0, 16, 20) size:12 color:dim()];
            [page note:@"12 • 2h 47m" at:CGRectMake(22, 0, 170, 20) size:13].textColor = dim();
        }];
        [page mark:length as:SGHidePlaylistLength];
        page.y += 24;
    } else {
        [page gone:SGHidePlaylistLength at:page.y];
    }
    CGFloat x = deck(page, SGHidePlaylistVideo, SGPreviewCoverStarboy, page.y + 4);
    actions(page, x, page.y + 4, @[@[SGHidePlaylistAddTo, @"plus.circle"], @[SGHidePlaylistDownload, @"arrow.down.circle"],
                                   @[SGHidePlaylistShare, @"square.and.arrow.up"], @[SGHidePlaylistMore, @"ellipsis"]]);
    [page symbol:@"shuffle" at:CGRectMake(kWide - kSide - 100, page.y + 4, 40, 48) size:21 color:SGAccentFill()];
    play(page, page.y + 4);
    page.y += 62;
    if ([page on:SGHidePlaylistPills]) {
        UIView *pills = [page box:nil at:CGRectMake(8, page.y, 260, 44) radius:0];
        [page in:pills draw:^{
            CGFloat x = 8;
            for (NSString *name in @[@"Add", @"Edit", @"Mix"])
                x += [page chip:SGL(name) at:CGPointMake(x, 6) height:32 fill:tile() ink:UIColor.whiteColor].bounds.size.width + 8;
        }];
        [page mark:pills as:SGHidePlaylistPills];
        page.y += 48;
    } else {
        [page gone:SGHidePlaylistPills at:page.y];
    }
    NSArray<NSString *> *songs = @[@"Starboy", @"Houdini", @"Blinding Lights", @"The Hills", @"Training Season"];
    SGPreviewCover covers[] = {SGPreviewCoverStarboy, SGPreviewCoverRadicalOptimism, SGPreviewCoverAfterHours, SGPreviewCoverBeauty, SGPreviewCoverRadicalOptimism};
    for (NSUInteger i = 0; i < songs.count; i++) {
        SGPreviewCover cover = covers[i];
        row(page, ^UIView *(CGRect at) { return [page cover:cover at:at radius:4]; }, 48, songs[i], cover == SGPreviewCoverRadicalOptimism ? @"Dua Lipa" : @"The Weeknd", YES);
    }
    page.y += 16;
}

#pragma mark - an album

static void merch(SGPreviewCanvas *page, NSInteger i, CGRect at) {
    NSString *names[] = {@"tshirt.fill", @"opticaldisc", @"bag.fill"};
    const NSInteger colors[] = {0x3A3A3E, 0x6B1A14, 0x28474F};
    [page blank:names[i % 3] color:colors[i % 3] at:at radius:8];
}

static void video(SGPreviewCanvas *page, SGPreviewCover cover, NSString *title, NSString *artist, CGRect at) {
    [page cover:cover at:at radius:8];
    [page disc:@"play.fill" at:CGRectMake(CGRectGetMidX(at) - 18, CGRectGetMidY(at) - 18, 36, 36) size:14 color:UIColor.whiteColor fill:[UIColor colorWithWhite:0 alpha:0.5]];
    words(page, at, title, artist);
}

void SGDrawAlbum(SGPreviewCanvas *page) {
    page.opensAt = 190;
    field(page, SGKeyAlbumBackdrop, SGPreviewCoverAfterHours, 0x8A1E17, 520);
    back(page);
    [page cover:SGPreviewCoverAfterHours at:CGRectMake((kWide - 252) / 2, 62, 252, 252) radius:6];
    page.y = 334;
    [page text:@"After Hours" at:CGRectMake(kSide, page.y, kText, 30) size:24 bold:YES];
    [page blank:@"person.fill" color:0x7A4630 at:CGRectMake(kSide, page.y + 38, 24, 24) radius:12];
    [page text:@"The Weeknd" at:CGRectMake(kSide + 32, page.y + 38, 200, 24) size:13 bold:YES];
    [page note:[NSString stringWithFormat:@"%@ • 2020", SGL(@"Album")] at:CGRectMake(kSide, page.y + 68, kText, 18) size:13].textColor = dim();
    page.y += 92;
    CGFloat x = deck(page, SGHideAlbumExplore, SGPreviewCoverAfterHours, page.y);
    actions(page, x, page.y, @[@[SGHideAlbumAddTo, @"plus.circle"], @[SGHideAlbumDownload, @"arrow.down.circle"], @[SGHideAlbumMore, @"ellipsis"]]);
    [page symbol:@"shuffle" at:CGRectMake(kWide - kSide - 100, page.y, 40, 48) size:21 color:SGAccentFill()];
    play(page, page.y);
    page.y += 60;
    for (NSString *song in @[@"Alone Again", @"Heartless", @"Faith", @"Blinding Lights", @"In Your Eyes"]) row(page, nil, 40, song, @"The Weeknd", YES);

    NSArray<NSString *> *names = @[@"Starboy", @"Beauty Behind the Madness"];
    shelf(page, SGHideAlbumMoreBy, CGSizeMake(150, 150), 50, ^(NSInteger i, CGRect at) {
        if (i < 2) [page cover:i ? SGPreviewCoverBeauty : SGPreviewCoverStarboy at:at radius:4];
        else [page blank:@"music.note" color:0x3A4658 at:at radius:4];
        words(page, at, i < 2 ? names[(NSUInteger)i] : @"Dawn FM", i ? i == 1 ? @"2015" : @"2022" : @"2016");
    });
    shelf(page, SGHideAlbumVideos, CGSizeMake(220, 124), 50, ^(NSInteger i, CGRect at) {
        video(page, i ? SGPreviewCoverStarboy : SGPreviewCoverAfterHours, i ? @"Starboy" : @"Blinding Lights", @"The Weeknd", at);
    });
    if ([page on:SGHideAlbumConcerts]) {
        CGFloat top = page.y;
        heading(page, [page nameOf:SGHideAlbumConcerts]);
        NSArray<NSArray *> *nights = @[@[@"14", @"London", @"Wembley Stadium"], @[@"22", @"Paris", @"Stade de France"]];
        for (NSArray<NSString *> *night in nights)
            row(page, ^UIView *(CGRect at) {
                UIView *day = [page box:tile() at:at radius:6];
                [page in:day draw:^{ [page middle:[page text:night[0] at:day.bounds size:18 bold:YES]]; }];
                return day;
            }, 48, night[1], night[2], NO);
        [page mark:[page box:nil at:CGRectMake(4, top + 16, kWide - 8, page.y - top - 16) radius:0] as:SGHideAlbumConcerts];
    } else {
        [page gone:SGHideAlbumConcerts at:page.y];
    }
    shelf(page, SGHideAlbumMerch, CGSizeMake(130, 130), 12, ^(NSInteger i, CGRect at) { merch(page, i, at); });
    shelf(page, SGHideAlbumYouMightLike, CGSizeMake(150, 150), 50, ^(NSInteger i, CGRect at) {
        if (i) [page blank:@"music.note" color:i == 1 ? 0x5B3F6E : 0x2F5B46 at:at radius:4];
        else [page cover:SGPreviewCoverRadicalOptimism at:at radius:4];
        words(page, at, i ? i == 1 ? @"Nightcall" : @"Discovery" : @"Radical Optimism", i ? i == 1 ? @"Kavinsky" : @"Daft Punk" : @"Dua Lipa");
    });
    page.y += 24;
}

#pragma mark - an artist

#define kArtistFlag(name) @"ios-creator-impl." name

static UIView *people(SGPreviewCanvas *page, NSInteger i, CGRect at) {
    const NSInteger colors[] = {0x6E4B7A, 0x3F6B62, 0x7A5A3A};
    return [page blank:@"person.fill" color:colors[i % 3] at:at radius:at.size.width / 2];
}

void SGDrawArtist(SGPreviewCanvas *page) {
    page.opensAt = 230;
    page.pageColor = ground();
    UIView *photo = [page box:nil at:CGRectMake(0, 0, kWide, 400) radius:0];
    photo.clipsToBounds = YES;
    BOOL blurred = [page on:SGKeyArtistPhotoFade];
    [page in:photo draw:^{
        [page cover:SGPreviewCoverArtist at:CGRectMake(0, 0, kWide, 400) radius:0];
        if (blurred) {
            // The lower half out of focus, more so toward the bottom.
            UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
            blur.frame = CGRectMake(0, 180, kWide, 220);
            CAGradientLayer *mask = [CAGradientLayer layer];
            mask.frame = blur.bounds;
            mask.colors = @[(id)UIColor.clearColor.CGColor, (id)UIColor.blackColor.CGColor];
            mask.endPoint = CGPointMake(0.5, 0.5);
            UIView *shape = [[UIView alloc] initWithFrame:blur.bounds];
            [shape.layer addSublayer:mask];
            blur.maskView = shape;
            [photo addSubview:blur];
        }
        [page fade:@[[ground() colorWithAlphaComponent:0], blurred ? ground() : [ground() colorWithAlphaComponent:0.55]] at:CGRectMake(0, 200, kWide, 200)];
    }];
    if (blurred) [page mark:[page box:nil at:CGRectMake(4, 190, kWide - 8, 206) radius:0] as:SGKeyArtistPhotoFade];
    else [page gone:SGKeyArtistPhotoFade at:290];
    back(page);
    NSString *onTop = kArtistFlag(@"context_menu_in_navigation_bar_enabled_artist");
    if ([page on:onTop]) [page mark:[page symbol:@"ellipsis" at:CGRectMake(kWide - 52, 58, 44, 44) size:20 color:UIColor.whiteColor] as:onTop];
    else [page gone:onTop at:58];

    CGFloat x = kSide;
    if ([page on:SGHideArtistVerified]) {
        [page mark:[page symbol:@"checkmark.seal.fill" at:CGRectMake(x, 352, 26, 34) size:21 color:SGColorRGB(0x4CB3FF)] as:SGHideArtistVerified];
        x += 34;
    } else {
        [page gone:SGHideArtistVerified at:352];
    }
    [page text:@"Dua Lipa" at:CGRectMake(x, 336, kWide - x - kSide, 58) size:46 bold:YES];
    page.y = 410;
    if ([page on:SGHideArtistListeners]) {
        UILabel *listeners = [page note:SGL(@"78.6M monthly listeners") at:CGRectMake(kSide, page.y, kText, 20) size:14];
        listeners.textColor = dim();
        [page mark:listeners as:SGHideArtistListeners];
        page.y += 28;
    } else {
        [page gone:SGHideArtistListeners at:page.y];
    }
    x = deck(page, SGHideArtistExplore, SGPreviewCoverArtist, page.y);
    if ([page on:SGHideArtistFollow]) {
        x = MAX(x, kSide);
        UIView *follow = [page chip:SGL(@"Follow") at:CGPointMake(x + 4, page.y + 8) height:32 fill:UIColor.clearColor ink:UIColor.whiteColor];
        follow.layer.borderWidth = 1;
        follow.layer.borderColor = white(0.5).CGColor;
        [page mark:follow as:SGHideArtistFollow];
        x += follow.bounds.size.width + 10;
    } else {
        [page gone:SGHideArtistFollow at:page.y];
    }
    actions(page, x, page.y, @[@[kArtistFlag(@"share_in_action_row_enabled_artist"), @"square.and.arrow.up"], @[SGHideArtistMore, @"ellipsis"]]);
    if ([page on:SGHideArtistShuffle]) [page mark:[page symbol:@"shuffle" at:CGRectMake(kWide - kSide - 100, page.y, 40, 48) size:21 color:SGAccentFill()] as:SGHideArtistShuffle];
    else [page gone:SGHideArtistShuffle at:page.y];
    play(page, page.y);
    page.y += 56;
    if ([page on:SGHideArtistTabBar]) {
        UIView *tabs = [page box:nil at:CGRectMake(8, page.y, 260, 44) radius:0];
        [page in:tabs draw:^{
            CGFloat x = 8;
            for (NSString *name in @[@"Music", @"Video", @"Merch"]) {
                BOOL chosen = x == 8;
                UILabel *label = [page text:SGL(name) at:CGRectMake(x, 8, 76, 24) size:14 bold:YES];
                [label sizeToFit];
                CGFloat wide = MIN(76, ceil(label.bounds.size.width));
                if (!chosen) label.textColor = dim();
                else [page box:SGAccentFill() at:CGRectMake(x, 36, wide, 2) radius:1];
                x += wide + 20;
            }
        }];
        [page mark:tabs as:SGHideArtistTabBar];
        page.y += 44;
    } else {
        [page gone:SGHideArtistTabBar at:page.y];
    }
    if ([page on:SGHideArtistLikedSongs]) {
        [page mark:row(page, ^UIView *(CGRect at) {
            UIView *art = [page cover:SGPreviewCoverArtist at:at radius:at.size.width / 2];
            [page disc:@"heart.fill" at:CGRectMake(CGRectGetMaxX(at) - 16, CGRectGetMaxY(at) - 18, 20, 20) size:10 color:UIColor.blackColor fill:SGAccentFill()];
            return art;
        }, 48, [page nameOf:SGHideArtistLikedSongs], @"12 • Dua Lipa", NO) as:SGHideArtistLikedSongs];
    } else {
        [page gone:SGHideArtistLikedSongs at:page.y];
    }
    if ([page on:SGHideArtistPopular]) {
        CGFloat top = page.y;
        heading(page, [page nameOf:SGHideArtistPopular]);
        NSArray<NSArray *> *songs = @[@[@"Houdini", @"1,204,118,402"], @[@"Training Season", @"861,930,275"], @[@"Illusion", @"512,406,118"]];
        for (NSUInteger i = 0; i < songs.count; i++) {
            [page text:@(i + 1).stringValue at:CGRectMake(kSide, page.y, 20, 56) size:14 bold:NO];
            UIView *line = [page box:nil at:CGRectMake(0, page.y, kWide, 56) radius:0];
            [page in:line draw:^{
                [page cover:SGPreviewCoverRadicalOptimism at:CGRectMake(44, 6, 44, 44) radius:4];
                [page text:songs[i][0] at:CGRectMake(100, 9, 220, 20) size:16 bold:NO];
                [page note:songs[i][1] at:CGRectMake(100, 30, 220, 17) size:13].textColor = dim();
                [page symbol:@"ellipsis" at:CGRectMake(kWide - 44, 0, 28, 56) size:17 color:dim()];
            }];
            page.y += 56;
        }
        [page mark:[page box:nil at:CGRectMake(4, top + 16, kWide - 8, page.y - top - 16) radius:0] as:SGHideArtistPopular];
    } else {
        [page gone:SGHideArtistPopular at:page.y];
    }
    if ([page on:SGHideArtistPick]) {
        CGFloat top = page.y;
        heading(page, [page nameOf:SGHideArtistPick]);
        row(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverRadicalOptimism at:at radius:4]; }, 80, @"Radical Optimism", SGL(@"Album"), NO);
        [page mark:[page box:nil at:CGRectMake(4, top + 16, kWide - 8, page.y - top - 16) radius:0] as:SGHideArtistPick];
    } else {
        [page gone:SGHideArtistPick at:page.y];
    }
    if ([page on:SGHideArtistReleases]) {
        CGFloat top = page.y;
        heading(page, [page nameOf:SGHideArtistReleases]);
        row(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverRadicalOptimism at:at radius:4]; }, 80, @"Radical Optimism", [@"2024 • " stringByAppendingString:SGL(@"Album")], NO);
        row(page, ^UIView *(CGRect at) { return [page blank:@"music.note" color:0x7A3A66 at:at radius:4]; }, 80, @"Future Nostalgia", [@"2020 • " stringByAppendingString:SGL(@"Album")], NO);
        [page mark:[page box:nil at:CGRectMake(4, top + 16, kWide - 8, page.y - top - 16) radius:0] as:SGHideArtistReleases];
    } else {
        [page gone:SGHideArtistReleases at:page.y];
    }
    SGCard playlists = ^(NSInteger i, CGRect at) {
        if (i) [page blank:@"music.note.list" color:i == 1 ? 0x2F5B7A : 0x6E5B2F at:at radius:4];
        else [page cover:SGPreviewCoverArtist at:at radius:4];
        words(page, at, i ? i == 1 ? @"Dance Hits" : @"Pop Rising" : @"Dua Lipa", nil);
    };
    shelf(page, SGHideArtistFeaturing, CGSizeMake(150, 150), 30, playlists);
    shelf(page, SGHideArtistVideos, CGSizeMake(220, 124), 50, ^(NSInteger i, CGRect at) {
        video(page, i ? SGPreviewCoverArtist : SGPreviewCoverRadicalOptimism, i ? @"Illusion" : @"Houdini", @"Dua Lipa", at);
    });
    if ([page on:SGHideArtistAbout]) {
        CGFloat top = page.y;
        heading(page, [page nameOf:SGHideArtistAbout]);
        UIView *about = [page cover:SGPreviewCoverArtist at:CGRectMake(kSide, page.y, kText, 220) radius:8];
        [page in:about draw:^{
            [page fade:@[UIColor.clearColor, [UIColor colorWithWhite:0 alpha:0.75]] at:CGRectMake(0, 90, kText, 130)];
            [page text:SGL(@"78.6M monthly listeners") at:CGRectMake(16, 176, kText - 32, 24) size:16 bold:YES];
        }];
        page.y += 220;
        [page mark:[page box:nil at:CGRectMake(4, top + 16, kWide - 8, page.y - top - 12) radius:0] as:SGHideArtistAbout];
    } else {
        [page gone:SGHideArtistAbout at:page.y];
    }
    shelf(page, SGHideArtistPlaylists, CGSizeMake(150, 150), 30, playlists);
    shelf(page, SGHideArtistFansAlsoLike, CGSizeMake(130, 130), 30, ^(NSInteger i, CGRect at) {
        people(page, i, at);
        [page middle:[page text:@[@"Charli xcx", @"Troye Sivan", @"Kylie Minogue"][(NSUInteger)i % 3] at:CGRectMake(at.origin.x, CGRectGetMaxY(at) + 8, at.size.width, 18) size:13 bold:NO]];
    });
    shelf(page, SGHideArtistAppearsOn, CGSizeMake(150, 150), 30, ^(NSInteger i, CGRect at) {
        [page blank:@"music.note" color:(const NSInteger[]){0x8A4B2A, 0x2A5B8A, 0x5B2A8A}[i % 3] at:at radius:4];
        words(page, at, @[@"One Kiss", @"Cold Heart", @"Electricity"][(NSUInteger)i % 3], nil);
    });
    shelf(page, SGHideArtistDiscoveredOn, CGSizeMake(150, 150), 30, ^(NSInteger i, CGRect at) {
        if (i) [page blank:@"music.note.list" color:i == 1 ? 0x3F6B62 : 0x6E4B7A at:at radius:4];
        else [page cover:SGPreviewCoverMosaic at:at radius:4];
        words(page, at, i ? i == 1 ? @"Pop Mix" : @"Dance Hits" : @"Late Night Drive", nil);
    });
    page.y += 24;
}

#pragma mark - the player

// One of the cards under the player: its name, and what it holds under that.
static void card(SGPreviewCanvas *page, NSString *key, NSInteger color, CGFloat tall, void (^draw)(CGFloat wide)) {
    if (![page on:key]) {
        [page gone:key at:page.y];
        return;
    }
    UIView *box = [page box:SGColorRGB(color) at:CGRectMake(kSide, page.y, kText, tall) radius:12];
    [page in:box draw:^{
        [page text:[page nameOf:key] at:CGRectMake(16, 14, kText - 32, 22) size:16 bold:YES];
        draw(kText);
    }];
    [page mark:box as:key];
    page.y += tall + 12;
}

void SGDrawPlayer(SGPreviewCanvas *page) {
    page.opensAt = 430;
    SGShownTrack *track = SGShownTrackNow();
    page.pageColor = ground();
    if ([page on:SGKeyPlayerBackdrop]) {
        UIView *behind = [page box:nil at:CGRectMake(0, 0, kWide, 800) radius:0];
        behind.clipsToBounds = YES;
        [page in:behind draw:^{
            [page playingCoverAt:CGRectMake(-250, -50, 900, 900) radius:0];
            UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
            blur.frame = behind.bounds;
            [behind addSubview:blur];
            [page fade:@[UIColor.clearColor, UIColor.clearColor, ground()] at:behind.bounds];
        }];
        [page mark:[page box:nil at:CGRectMake(4, 440, kWide - 8, 300) radius:0] as:SGKeyPlayerBackdrop];
    } else {
        [page fade:@[SGColorRGB(0x4A4A4E), ground()] at:CGRectMake(0, 0, kWide, 800)];
        [page gone:SGKeyPlayerBackdrop at:440];
    }
    BOOL glass = [page on:SGKeyPlayer];
    for (NSInteger i = 0; i < 2; i++) {
        CGRect at = CGRectMake(i ? kWide - 60 : 16, 58, 44, 44);
        NSString *glyph = i ? @"ellipsis" : @"chevron.down";
        if (glass) [page disc:glyph at:at size:18 color:UIColor.whiteColor fill:nil];
        else [page symbol:glyph at:at size:19 color:UIColor.whiteColor];
    }
    [page mark:[page box:nil at:CGRectMake(8, 52, kWide - 16, 56) radius:0] as:SGKeyPlayer];
    [page middle:[page text:track.album.length ? track.album : @"Beauty Behind the Madness" at:CGRectMake(70, 58, kWide - 140, 44) size:13 bold:YES]];
    UIView *cover = [page playingCoverAt:CGRectMake(24, 138, 354, 354) radius:8];
    for (NSString *key in @[SGKeyHideFullScreenCover, @"ios-feature-canvas.canvas_enabled"]) [page mark:cover as:key];
    if ([page on:SGKeyHideVideoSwitch]) {
        UIView *chip = [page box:nil at:CGRectMake(20, 504, 220, 32) radius:0];
        [page in:chip draw:^{ [page chip:[page nameOf:SGKeyHideVideoSwitch] at:CGPointMake(4, 2) height:28 fill:white(0.16) ink:UIColor.whiteColor]; }];
        [page mark:chip as:SGKeyHideVideoSwitch];
    } else {
        [page gone:SGKeyHideVideoSwitch at:504];
    }
    [page text:track.title ?: @"The Hills" at:CGRectMake(24, 546, 300, 28) size:22 bold:YES];
    [page note:track.artist ?: @"The Weeknd" at:CGRectMake(24, 575, 300, 20) size:16];
    void (^part)(NSString *, NSString *, CGRect, CGFloat) = ^(NSString *key, NSString *glyph, CGRect at, CGFloat size) {
        if (![page on:key]) [page gone:key at:at.origin.y];
        else [page mark:[page symbol:glyph at:at size:size color:UIColor.whiteColor] as:key];
    };
    part(SGHideAddTo, @"plus.circle", CGRectMake(kWide - 64, 552, 44, 44), 25);
    if ([page on:SGHideLyricsInline]) [page mark:[page text:@"Across the quiet water" at:CGRectMake(24, 601, 354, 22) size:14 bold:YES] as:SGHideLyricsInline];
    else [page gone:SGHideLyricsInline at:601];
    [page unmirrored:^{
        [page box:white(0.3) at:CGRectMake(24, 636, 354, 4) radius:2];
        [page box:UIColor.whiteColor at:CGRectMake(24, 636, 122, 4) radius:2];
        [page disc:@"circle.fill" at:CGRectMake(140, 632, 12, 12) size:8 color:UIColor.whiteColor fill:UIColor.whiteColor];
        [page note:@"1:23" at:CGRectMake(24, 646, 60, 16) size:12];
        UILabel *left = [page note:@"-2:39" at:CGRectMake(318, 646, 60, 16) size:12];
        left.textAlignment = NSTextAlignmentRight;
        part(SGHideShuffle, @"shuffle", CGRectMake(18, 684, 44, 44), 22);
        [page symbol:@"backward.end.fill" at:CGRectMake(94, 684, 44, 44) size:27 color:UIColor.whiteColor];
        [page disc:@"play.fill" at:CGRectMake(169, 674, 64, 64) size:26 color:UIColor.blackColor fill:UIColor.whiteColor];
        [page symbol:@"forward.end.fill" at:CGRectMake(264, 684, 44, 44) size:27 color:UIColor.whiteColor];
        part(SGHideRepeat, @"repeat", CGRectMake(340, 684, 44, 44), 22);
    }];
    if ([page on:SGHideConnect]) {
        UIView *device = [page box:nil at:CGRectMake(14, 752, 44, 40) radius:0];
        [page in:device draw:^{ [page devicesAt:device.bounds color:UIColor.whiteColor]; }];
        [page mark:device as:SGHideConnect];
    } else {
        [page gone:SGHideConnect at:752];
    }
    part(SGHideShare, @"square.and.arrow.up", CGRectMake(300, 752, 44, 40), 18);
    part(SGHideQueue, @"line.3.horizontal", CGRectMake(344, 752, 44, 40), 19);

    page.y = 812;
    card(page, SGHideLyricsCard, 0x8A4B2A, 190, ^(CGFloat wide) {
        NSArray<NSString *> *lines = @[@"Across the quiet water", @"I can hear you calling", @"Like a light in the harbor"];
        for (NSUInteger i = 0; i < 3; i++) [page text:lines[i] at:CGRectMake(16, 54 + i * 38, wide - 32, 32) size:22 bold:YES].textColor = white(i ? 0.6 : 1);
    });
    card(page, SGHideAboutArtist, 0x2A2A2A, 250, ^(CGFloat wide) {
        [page playingCoverAt:CGRectMake(0, 48, wide, 140) radius:0];
        [page text:track.artist ?: @"The Weeknd" at:CGRectMake(16, 198, 200, 22) size:16 bold:YES];
        [page note:SGL(@"78.6M monthly listeners") at:CGRectMake(16, 221, wide - 32, 18) size:13];
    });
    card(page, SGHideRelatedVideos, 0x2A2A2A, 200, ^(CGFloat wide) {
        for (NSInteger i = 0; i < 2; i++) video(page, i ? SGPreviewCoverAfterHours : SGPreviewCoverStarboy, i ? @"Blinding Lights" : @"Starboy", nil, CGRectMake(16 + i * 212, 48, 200, 112));
    });
    card(page, SGHideSongDNA, 0x2B2540, 118, ^(CGFloat wide) {
        for (NSInteger i = 0; i < 3; i++) people(page, i, CGRectMake(16 + i * 64, 50, 52, 52));
    });
    card(page, SGHideLiveEvents, 0x2A2A2A, 118, ^(CGFloat wide) {
        UIView *day = [page box:white(0.12) at:CGRectMake(16, 50, 52, 52) radius:6];
        [page in:day draw:^{ [page middle:[page text:@"14" at:day.bounds size:18 bold:YES]]; }];
        [page text:@"London" at:CGRectMake(80, 55, 200, 20) size:16 bold:NO];
        [page note:@"Wembley Stadium" at:CGRectMake(80, 77, 200, 18) size:13];
    });
    card(page, SGHideExploreArtist, 0x2A2A2A, 190, ^(CGFloat wide) {
        for (NSInteger i = 0; i < 3; i++) [page cover:(SGPreviewCover)(SGPreviewCoverStarboy + i) at:CGRectMake(16 + i * 112, 48, 102, 126) radius:8];
    });
    card(page, SGHideCredits, 0x2A2A2A, 140, ^(CGFloat wide) {
        NSArray<NSString *> *names = @[track.artist ?: @"The Weeknd", @"Alex Morgan"];
        for (NSUInteger i = 0; i < 2; i++) [page text:names[i] at:CGRectMake(16, 52 + i * 38, wide - 32, 28) size:15 bold:NO];
    });
    card(page, SGHideMerch, 0x2A2A2A, 164, ^(CGFloat wide) {
        for (NSInteger i = 0; i < 3; i++) merch(page, i, CGRectMake(16 + i * 112, 48, 100, 100));
    });
    card(page, SGHideRecommendations, 0x2A2A2A, 190, ^(CGFloat wide) {
        for (NSInteger i = 0; i < 3; i++) {
            CGRect at = CGRectMake(16 + i * 112, 48, 100, 100);
            [page cover:(SGPreviewCover)(SGPreviewCoverAfterHours + i) at:at radius:4];
            words(page, at, @[@"Heartless", @"Often", @"Houdini"][(NSUInteger)i], nil);
        }
    });
    page.y += 8;
}

// Spotify's full screen lyrics, in the playing song's color or on glass, with a word the source has starred out.
void SGDrawLyrics(SGPreviewCanvas *page) {
    SGShownTrack *track = SGShownTrackNow();
    const CGFloat tall = 340;
    BOOL glass = [page on:SGKeyLyricsCard];
    page.pageColor = glass ? ground() : SGColorRGB(0x8A4B2A);
    if (glass) {
        UIView *behind = [page box:nil at:CGRectMake(0, 0, kWide, tall) radius:0];
        behind.clipsToBounds = YES;
        [page in:behind draw:^{ [page playingCoverAt:CGRectMake(-50, -40, 510, 510) radius:0]; }];
        [page glassAt:CGRectMake(0, 0, kWide, tall) radius:0];
    }
    [page mark:[page box:nil at:CGRectMake(4, 4, kWide - 8, 240) radius:0] as:SGKeyLyricsCard];
    [page disc:@"chevron.down" at:CGRectMake(16, 16, 36, 36) size:15 color:UIColor.whiteColor fill:[UIColor colorWithWhite:0 alpha:0.3]];
    [page middle:[page text:track.title ?: @"The Hills" at:CGRectMake(64, 15, kWide - 128, 20) size:14 bold:YES]];
    [page middle:[page note:track.artist ?: @"The Weeknd" at:CGRectMake(64, 34, kWide - 128, 18) size:13]].textColor = white(0.8);
    BOOL filled = [page on:SGKeyLyricsFillWords];
    NSArray<NSString *> *lines = @[@"Across the quiet water", filled ? @"I'm a damn fool for you" : @"I'm a **** fool for you", @"Like a light in the harbor"];
    for (NSUInteger i = 0; i < lines.count; i++) {
        UILabel *line = [page text:lines[i] at:CGRectMake(24, 72 + i * 46, kWide - 48, 36) size:25 bold:YES];
        line.textColor = i < 2 ? UIColor.whiteColor : white(0.6);
        if (i != 1) continue;
        if (filled) [page mark:line as:SGKeyLyricsFillWords];
        else [page gone:SGKeyLyricsFillWords at:line.frame.origin.y];
    }
    [page unmirrored:^{
        [page box:white(0.3) at:CGRectMake(24, 226, 354, 4) radius:2];
        [page box:UIColor.whiteColor at:CGRectMake(24, 226, 122, 4) radius:2];
        [page disc:@"circle.fill" at:CGRectMake(140, 222, 12, 12) size:8 color:UIColor.whiteColor fill:UIColor.whiteColor];
        [page note:@"1:23" at:CGRectMake(24, 236, 60, 16) size:12].textColor = white(0.8);
        UILabel *left = [page note:@"-2:39" at:CGRectMake(318, 236, 60, 16) size:12];
        left.textAlignment = NSTextAlignmentRight;
        left.textColor = white(0.8);
        [page disc:@"pause.fill" at:CGRectMake(169, 260, 64, 64) size:26 color:UIColor.blackColor fill:UIColor.whiteColor];
    }];
    page.y = tall;
}

// What the Appearance page sets: the page's black, the accent, the typeface and the AI label.
void SGDrawAppearance(SGPreviewCanvas *page) {
    BOOL black = [page on:SGKeyAmoled];
    UIColor *back = black ? UIColor.blackColor : ground(), *accent = SGColorRGB(SGAccentRGB());
    page.pageColor = back;
    [page fade:@[SGColorRGB(0x7A1830), back] at:CGRectMake(0, 0, kWide, 190)];
    [page mark:[page box:nil at:CGRectMake(4, 4, kWide - 8, 180) radius:0] as:SGKeyAmoled];
    [page gone:SGKeyAmoled at:0];
    [page symbol:@"arrow.backward" at:CGRectMake(8, 14, 44, 44) size:20 color:UIColor.whiteColor];
    [page text:@"Starboy" at:CGRectMake(kSide, 64, 240, 30) size:24 bold:YES];
    UILabel *info = [page note:[NSString stringWithFormat:@"%@ • The Weeknd", SGL(@"Album")] at:CGRectMake(kSide, 98, 240, 18) size:13];
    info.textColor = dim();
    for (NSString *key in @[@"Font"]) [page mark:[page box:nil at:CGRectMake(8, 58, 260, 62) radius:0] as:key];
    [page symbol:@"plus.circle" at:CGRectMake(8, 126, 40, 48) size:21 color:dim()];
    [page symbol:@"arrow.down.circle.fill" at:CGRectMake(50, 126, 40, 48) size:21 color:accent];
    [page symbol:@"ellipsis" at:CGRectMake(92, 126, 40, 48) size:21 color:dim()];
    UIView *buttons = [page box:nil at:CGRectMake(kWide - 124, 122, 116, 56) radius:0];
    [page in:buttons draw:^{
        [page symbol:@"shuffle" at:CGRectMake(8, 4, 40, 48) size:21 color:accent];
        [page disc:@"play.fill" at:CGRectMake(60, 4, 48, 48) size:20 color:UIColor.blackColor fill:accent];
    }];
    [page mark:buttons as:@"Accent color"];
    page.y = 182;
    row(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverStarboy at:at radius:4]; }, 48, @"Starboy", @"The Weeknd, Daft Punk", YES);
    UIView *second = row(page, ^UIView *(CGRect at) { return [page blank:@"waveform" color:0x3F4A6B at:at radius:4]; }, 48, @"Neon Dreams", [page on:SGKeyAIBadges] ? @"" : @"Synth Parade", YES);
    if ([page on:SGKeyAIBadges]) {
        [page in:second draw:^{
            [page chip:@"AI" at:CGPointMake(76, 34) height:17 fill:white(0.2) ink:UIColor.whiteColor];
            [page note:@"Synth Parade" at:CGRectMake(110, 34, 200, 17) size:13].textColor = dim();
        }];
    }
    [page mark:second as:SGKeyAIBadges];
    page.y += 8;
}

#pragma mark - the bars

#define kBarFlag(name) @"ios-feature-nowplayingbar." name

static void miniPlayer(SGPreviewCanvas *page, CGFloat y) {
    UIView *bar = [page box:SGColorRGB(0x5A1428) at:CGRectMake(8, y, kWide - 16, 56) radius:8];
    [page in:bar draw:^{
        [page cover:SGPreviewCoverStarboy at:CGRectMake(8, 8, 40, 40) radius:4];
        CGFloat x = kWide - 16 - 44;
        [page symbol:@"play.fill" at:CGRectMake(x, 6, 40, 44) size:20 color:UIColor.whiteColor];
        NSString *like = kBarFlag(@"add_button"), *lines = kBarFlag(@"two_lines_information_unit");
        if ([page on:like]) {
            x -= 42;
            [page mark:[page symbol:@"plus.circle" at:CGRectMake(x, 6, 40, 44) size:21 color:UIColor.whiteColor] as:like];
        }
        if ([page on:SGHideBarConnect]) {
            x -= 42;
            UIView *device = [page box:nil at:CGRectMake(x, 6, 40, 44) radius:0];
            [page in:device draw:^{ [page devicesAt:device.bounds color:UIColor.whiteColor]; }];
            [page mark:device as:SGHideBarConnect];
        }
        CGFloat wide = x - 60;
        if ([page on:lines]) {
            UIView *text = [page box:nil at:CGRectMake(54, 8, wide, 40) radius:0];
            [page in:text draw:^{
                [page text:@"Starboy" at:CGRectMake(2, 2, wide - 4, 18) size:13 bold:YES];
                [page note:@"The Weeknd" at:CGRectMake(2, 20, wide - 4, 17) size:13];
            }];
            [page mark:text as:lines];
        } else {
            [page text:@"Starboy • The Weeknd" at:CGRectMake(56, 8, wide, 40) size:13 bold:YES];
        }
        [page box:white(0.3) at:CGRectMake(8, 54, kWide - 32, 2) radius:1];
        [page box:UIColor.whiteColor at:CGRectMake(8, 54, 140, 2) radius:1];
    }];
    for (NSString *key in @[SGHideBarConnect, kBarFlag(@"add_button"), kBarFlag(@"two_lines_information_unit")]) if (![page on:key]) [page gone:key at:y];
}

// The foot of a page: rows, the bar over them and the tabs under it.
void SGDrawMiniPlayer(SGPreviewCanvas *page) {
    page.pageColor = ground();
    page.y = 8;
    row(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverRadicalOptimism at:at radius:4]; }, 48, @"Houdini", @"Dua Lipa", YES);
    row(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverAfterHours at:at radius:4]; }, 48, @"Blinding Lights", @"The Weeknd", YES);
    page.y += 8;
    miniPlayer(page, page.y);
    page.y += 64;
    NSArray *tabs = @[@[@"home", @"Home"], @[@"search", @"Search"], @[@"collection", @"Your Library"]];   // Spotify's own glyphs
    for (NSUInteger i = 0; i < 3; i++) {
        CGFloat wide = kWide / 3;
        UIView *slot = [page box:nil at:CGRectMake(i * wide, page.y, wide, 28) radius:0];
        UIView *icon = SGTabIconView(tabs[i][0], NO, i ? dim() : UIColor.whiteColor);
        icon.frame = CGRectMake((wide - 24) / 2, 2, 24, 24);
        if (icon) [slot addSubview:icon];
        UILabel *name = [page middle:[page text:SGL(tabs[i][1]) at:CGRectMake(i * wide, page.y + 29, wide, 14) size:10 bold:NO]];
        if (i) name.textColor = dim();
    }
    page.y += 54;
}

void SGDrawTabBar(SGPreviewCanvas *page, NSArray<NSDictionary *> *tabs, NSInteger apart) {
    page.pageColor = ground();
    page.y = 8;
    row(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverBeauty at:at radius:4]; }, 48, @"The Hills", @"The Weeknd", YES);
    page.y += 4;
    // Tabs set apart stand at the trailing end with a gap before them.
    CGFloat gap = apart > 0 && apart < (NSInteger)tabs.count ? 28 : 0, wide = (kWide - 8 - gap) / MAX(1, tabs.count);
    UIView *bar = [page box:nil at:CGRectMake(4, page.y, kWide - 8, 54) radius:0];
    [page in:bar draw:^{
        for (NSUInteger i = 0; i < tabs.count; i++) {
            CGFloat x = i * wide + (i >= tabs.count - (NSUInteger)MAX(0, apart) ? gap : 0);
            UIView *slot = [page box:nil at:CGRectMake(x, 6, wide, 28) radius:0];
            UIView *icon = tabs[i][@"icon"];
            icon.frame = CGRectMake((wide - 24) / 2, 2, 24, 24);
            if (icon) [slot addSubview:icon];
            UILabel *name = [page middle:[page text:tabs[i][@"title"] at:CGRectMake(x + 1, 35, wide - 2, 14) size:10 bold:NO]];
            if (i) name.textColor = dim();
        }
    }];
    [page mark:bar as:@"tabs"];
    page.y += 62;
}
