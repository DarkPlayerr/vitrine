#import "RedesignedPages.h"
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRDiscView.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/Navbar/TabBarColor.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Library/Library.h"
#import "Redesigned/Search/Search.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Redesigned/Album/Album.h"
#import "Redesigned/Artist/Artist.h"
#import "Shared/PreviewArtwork/SGPreviewArtwork.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/Flags/Flags.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRGlassLook.h"
#import "Redesigned/Player/Player.h"

static const CGFloat kWide = 402, kSide = 20, kText = kWide - 2 * kSide;

static UIColor *white(CGFloat alpha) { return [UIColor colorWithWhite:1 alpha:alpha]; }

// `rgb` taken toward black, as the pages' fields are.
static UIColor *deep(NSInteger rgb, CGFloat share) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0 * share green:((rgb >> 8) & 0xFF) / 255.0 * share blue:(rgb & 0xFF) / 255.0 * share alpha:1];
}

#pragma mark - what the pages share

static void title(SGPreviewCanvas *page, NSString *name) {
    [page text:name at:CGRectMake(kSide, 58, 220, 44) size:32 bold:YES];
}

static void pinned(SGPreviewCanvas *page) {
    [page disc:@"chevron.backward" at:CGRectMake(16, 58, 44, 44) size:18 color:UIColor.whiteColor fill:nil];
    [page disc:@"ellipsis" at:CGRectMake(kWide - 60, 58, 44, 44) size:18 color:UIColor.whiteColor fill:nil];
}

static UIView *heading(SGPreviewCanvas *page, NSString *name) {
    page.y += 26;
    UIView *label = [page text:name at:CGRectMake(kSide, page.y, kText, 28) size:22 bold:YES];
    page.y += 40;
    return label;
}

typedef void (^SGRCard)(NSInteger index, CGRect frame);

static void words(SGPreviewCanvas *page, CGRect under, NSString *name, NSString *line) {
    [page text:name at:CGRectMake(under.origin.x, CGRectGetMaxY(under) + 8, under.size.width, 18) size:14 bold:NO].adjustsFontSizeToFitWidth = NO;   // cut at its end, as Spotify does
    if (line) [page note:line at:CGRectMake(under.origin.x, CGRectGetMaxY(under) + 27, under.size.width, 16) size:12];
}

// Cards under a heading, running off the page; `key` nil for one no switch is about.
static void shelf(SGPreviewCanvas *page, NSString *key, NSString *name, CGSize card, CGFloat under, SGRCard draw) {
    if (key && ![page on:key]) {
        [page gone:key at:page.y];
        return;
    }
    CGFloat top = page.y, tall = 66 + card.height + under;
    UIView *box = [page box:nil at:CGRectMake(0, top, kWide, tall) radius:0];
    page.y = 0;
    [page in:box draw:^{
        heading(page, name);
        for (NSInteger i = 0; kSide + i * (card.width + 12) < kWide; i++) draw(i, CGRectMake(kSide + i * (card.width + 12), page.y, card.width, card.height));
    }];
    page.y = top + tall;
    [page mark:box as:key];
}

static void hairline(SGPreviewCanvas *page, CGFloat x) {
    [page box:SGRHairline() at:CGRectMake(x, page.y - 0.5, kWide - x - kSide, 0.5) radius:0];
}

static UIView *song(SGPreviewCanvas *page, SGPreviewCover cover, NSString *name, NSString *artist) {
    UIView *line = [page box:nil at:CGRectMake(0, page.y, kWide, 60) radius:0];
    [page in:line draw:^{
        [page cover:cover at:CGRectMake(kSide, 6, 48, 48) radius:6];
        [page text:name at:CGRectMake(80, 11, 250, 20) size:16 bold:NO];
        [page note:artist at:CGRectMake(80, 32, 250, 17) size:13];
        [page symbol:@"ellipsis" at:CGRectMake(kWide - 48, 0, 28, 60) size:16 color:SGRPageSecondary()];
    }];
    page.y += 60;
    hairline(page, 80);
    return line;
}

// The cover the Appearance page chose for playlists and albums, over the page's own field. Returns where the title goes.
static CGFloat cover(SGPreviewCanvas *page, SGPreviewCover picture, NSString *address, NSInteger color, BOOL moving, NSString *motion) {
    BOOL disc = SGHidden(SGRKeyAlbumDisc), full = moving || (!disc && SGEnabled(SGRKeyFullBleedCovers));
    page.pageColor = deep(color, 0.42);
    [page fade:@[deep(color, 0.95), deep(color, 0.8), deep(color, 0.42)] at:CGRectMake(0, 0, kWide, 900)];
    CGFloat bottom;
    UIView *shown;
    if (full) {
        shown = [page cover:picture at:CGRectMake(0, 0, kWide, kWide + 20) radius:0];
        // Dissolving into the field, whose color here is that of its own height.
        CAGradientLayer *mask = [CAGradientLayer layer];
        mask.frame = shown.bounds;
        mask.colors = @[(id)UIColor.blackColor.CGColor, (id)UIColor.blackColor.CGColor, (id)UIColor.clearColor.CGColor];
        mask.locations = @[@0, @0.62, @1];
        shown.layer.mask = mask;
        if (moving) [page move:shown];
        bottom = kWide - 24;
    } else {
        CGRect square = CGRectMake(68, 72, kWide - 136, kWide - 136);
        if (disc) {
            CGRect beside = SGRDiscBeside(&square, kWide);
            SGRDiscView *record = [[SGRDiscView alloc] initWithFrame:beside];
            if (UIApplication.sharedApplication.userInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft)
                record.frame = CGRectMake(kWide - CGRectGetMaxX(beside), beside.origin.y, beside.size.width, beside.size.height);
            record.artwork = SGPreviewCachedArtwork(address) ?: SGPlaceholderArtwork(deep(color, 1));
            [page addSubview:record];
        }
        shown = [page cover:picture at:square radius:10];
        bottom = CGRectGetMaxY(square) + 18;
    }
    if (motion) [page mark:shown as:motion];
    return bottom;
}

// Shuffle, Play and what stands after them, in the middle of the page.
static void actions(SGPreviewCanvas *page) {
    CGFloat x = (kWide - 160 - 3 * 48 - 3 * 12) / 2;
    [page disc:@"shuffle" at:CGRectMake(x, page.y, 48, 48) size:18 color:UIColor.whiteColor fill:white(0.14)];
    UIView *play = [page box:UIColor.whiteColor at:CGRectMake(x + 60, page.y, 160, 48) radius:24];
    [page in:play draw:^{
        [page symbol:@"play.fill" at:CGRectMake(44, 0, 20, 48) size:17 color:UIColor.blackColor];
        [page text:SGL(@"Play") at:CGRectMake(74, 0, 80, 48) size:17 bold:YES].textColor = UIColor.blackColor;
    }];
    [page disc:@"plus" at:CGRectMake(x + 232, page.y, 48, 48) size:19 color:UIColor.whiteColor fill:white(0.14)];
    [page disc:@"arrow.down" at:CGRectMake(x + 292, page.y, 48, 48) size:18 color:UIColor.whiteColor fill:white(0.14)];
    page.y += 48;
}

// The top of Home and of Your Library in the playing song's color.
static void wash(SGPreviewCanvas *page, NSString *key) {
    if (![page on:key]) {
        [page gone:key at:0];
        return;
    }
    [page fade:@[deep(0xA3203A, 0.75), deep(0xA3203A, 0.3), UIColor.blackColor] at:CGRectMake(0, 0, kWide, 560)];
    [page mark:[page box:nil at:CGRectMake(4, 4, kWide - 8, 220) radius:0] as:key];
}

#pragma mark - Home

void SGRDrawHome(SGPreviewCanvas *page) {
    page.opensAt = 46;
    BOOL styled = [page on:SGRKeyHomeLook];
    wash(page, styled ? SGRKeyHomePlayingColour : nil);
    title(page, SGL(@"Home"));
    [page mark:[page box:nil at:CGRectMake(8, 52, kWide - 16, 56) radius:0] as:SGRKeyHomeKeepTitle];
    if (styled) {
        // The filters and the avatar in one pill, which New Music Friday puts a ring around.
        UIView *pill = [page glassAt:CGRectMake(kWide - kSide - 92, 58, 92, 44) radius:22];
        [page in:pill draw:^{
            [page symbol:@"line.3.horizontal.decrease" at:CGRectMake(4, 0, 44, 44) size:18 color:UIColor.whiteColor];
            [page cover:SGPreviewCoverArtist at:CGRectMake(52, 6, 32, 32) radius:16];
        }];
        if ([page on:SGRKeyHomeFridayRing]) {
            UIView *ring = [page box:nil at:CGRectMake(kWide - kSide - 95, 55, 98, 50) radius:25];
            ring.layer.borderWidth = 2;
            ring.layer.borderColor = SGRAccent().CGColor;
            [page mark:ring as:SGRKeyHomeFridayRing];
        }
    } else {
        [page cover:SGPreviewCoverArtist at:CGRectMake(kWide - kSide - 36, 62, 36, 36) radius:18];
    }
    [page gone:SGRKeyHomeFridayRing at:58];
    page.y = 116;
    CGFloat top = page.y;
    if (styled && [page on:SGRKeyHomeTopPicks]) {
        NSString *from = SGRHomeTopPicksFrom() ?: SGL(@"Top picks");
        if ([page on:SGRKeyHomeTopPicksColour]) [page fade:@[UIColor.clearColor, deep(0xA3203A, 0.5), UIColor.clearColor] at:CGRectMake(0, page.y - 8, kWide, 360)];
        if ([page on:SGRKeyHomeTopPicksHeading]) {
            page.y -= 14;
            [page mark:heading(page, from) as:SGRKeyHomeTopPicksHeading];
        } else {
            [page gone:SGRKeyHomeTopPicksHeading at:page.y];
        }
        NSArray<NSArray *> *picks = @[@[@"Starboy", @"The Weeknd", @0xA3203A, @(SGPreviewCoverStarboy)],
                                      @[@"Radical Optimism", @"Dua Lipa", @0x12708E, @(SGPreviewCoverRadicalOptimism)]];
        for (NSUInteger i = 0; i < picks.count; i++) {
            NSArray *pick = picks[i];
            UIView *card = [page box:deep([pick[2] integerValue], 0.72) at:CGRectMake(kSide + i * 253, page.y, 241, 317) radius:16];
            [page in:card draw:^{
                [page cover:(SGPreviewCover)[pick[3] integerValue] at:CGRectMake(0, 0, 241, 241) radius:0];
                [page text:pick[0] at:CGRectMake(16, 258, 209, 22) size:17 bold:YES];
                [page note:pick[1] at:CGRectMake(16, 281, 209, 18) size:14];
            }];
        }
        page.y += 317 + 16;
        UIView *all = [page box:nil at:CGRectMake(4, top - 4, kWide - 8, page.y - top - 4) radius:0];
        for (NSString *key in @[SGRKeyHomeTopPicks, SGRKeyHomeTopPicksColour, @"Cards from"]) [page mark:all as:key];
    }
    [page gone:SGRKeyHomeTopPicks at:top];
    if ([page on:SGRKeyHomeHideShortcuts]) {
        BOOL glass = styled && [page on:SGRKeyHomeGlassTiles];
        NSArray<NSString *> *names = @[SGL(@"Liked Songs"), @"After Hours", @"Late Night Drive", @"Dua Lipa", @"Beauty Behind the Madness", SGL(@"DJ")];
        static const NSInteger colors[] = {0x5B3FD6, 0x8A1E17, 0x6B2A3A, 0x7A4630, 0x4A4A4E, 0x1B57C9};
        UIView *grid = [page box:nil at:CGRectMake(kSide - 4, page.y - 4, kText + 8, 3 * 56) radius:0];
        [page in:grid draw:^{
            CGFloat wide = (kText - 8) / 2;
            for (NSInteger i = 0; i < 6; i++) {
                CGRect frame = CGRectMake(4 + i % 2 * (wide + 8), 4 + i / 2 * 56, wide, 48);
                UIView *card = glass ? [page glassAt:frame radius:12] : [page box:styled ? deep(colors[i], 0.5) : white(0.1) at:frame radius:styled ? 12 : 6];
                [page in:card draw:^{
                    CGRect art = CGRectMake(5, 5, 38, 38);
                    if (i == 0) [page picture:SGRLikedSongsPicture(SGInt(SGRKeyLikedColors, 0), 96) at:art radius:7];
                    else if (i == 5) [page blank:@"dot.radiowaves.left.and.right" color:0x1B57C9 at:art radius:7];
                    else [page cover:(SGPreviewCover[]){0, SGPreviewCoverAfterHours, SGPreviewCoverMosaic, SGPreviewCoverArtist, SGPreviewCoverBeauty}[i] at:art radius:7];
                    [page text:names[(NSUInteger)i] at:CGRectMake(52, 4, wide - 60, 40) size:13 bold:YES].numberOfLines = 2;
                }];
            }
        }];
        for (NSString *key in @[SGRKeyHomeHideShortcuts, SGRKeyHomeGlassTiles]) [page mark:grid as:key];
        page.y += 3 * 56;
    }
    [page gone:SGRKeyHomeHideShortcuts at:page.y];
    [page mark:[page box:nil at:CGRectMake(4, 52, kWide - 8, 300) radius:0] as:SGRKeyHomeLook];
    [page gone:SGRKeyHomeLook at:0];
    if ([page on:SGRKeyHomeSongSuggestions]) {
        page.y += 16;
        UIView *card = [page box:deep(0x12708E, 0.6) at:CGRectMake(kSide, page.y, kText, 88) radius:16];
        [page in:card draw:^{
            [page cover:SGPreviewCoverRadicalOptimism at:CGRectMake(12, 12, 64, 64) radius:8];
            [page text:@"Illusion" at:CGRectMake(90, 22, 150, 22) size:17 bold:YES];
            [page note:@"Dua Lipa" at:CGRectMake(90, 46, 150, 18) size:14];
            [page symbol:@"hand.thumbsdown" at:CGRectMake(kText - 100, 22, 44, 44) size:20 color:UIColor.whiteColor];
            [page symbol:@"hand.thumbsup" at:CGRectMake(kText - 54, 22, 44, 44) size:20 color:UIColor.whiteColor];
        }];
        [page mark:card as:SGRKeyHomeSongSuggestions];
        page.y += 88;
    } else {
        [page gone:SGRKeyHomeSongSuggestions at:page.y];
    }
    if ([page on:SGRKeyHomePreviews]) {
        page.y += 16;
        UIView *card = [page box:deep(0x8A1E17, 0.7) at:CGRectMake(kSide, page.y, kText, 220) radius:16];
        [page in:card draw:^{
            [page move:[page cover:SGPreviewCoverAfterHours at:CGRectMake(12, 12, kText - 24, 136) radius:10]];
            [page text:@"After Hours" at:CGRectMake(16, 160, 220, 22) size:17 bold:YES];
            [page note:@"The Weeknd" at:CGRectMake(16, 184, 220, 18) size:14];
            [page disc:@"play.fill" at:CGRectMake(kText - 56, 162, 40, 40) size:16 color:UIColor.blackColor fill:UIColor.whiteColor];
        }];
        [page mark:card as:SGRKeyHomePreviews];
        page.y += 220;
    } else {
        [page gone:SGRKeyHomePreviews at:page.y];
    }
    // The shelves Home has shown, by the names the switches below have; the first seven, as Home itself has about that many.
    NSArray<NSString *> *seen = SGRHomeShelvesSeen();
    static const SGPreviewCover covers[] = {SGPreviewCoverBeauty, SGPreviewCoverRadicalOptimism, SGPreviewCoverStarboy, SGPreviewCoverAfterHours, SGPreviewCoverMosaic};
    const SGPreviewCover *kinds = covers;
    NSArray<NSString *> *names = @[@"Beauty Behind the Madness", @"Radical Optimism", @"Starboy", @"After Hours", @"Late Night Drive"];
    for (NSUInteger s = 0; s < MAX(1, MIN(7, seen.count)); s++)
        shelf(page, s < seen.count ? SGRHomeShelfHideKey(seen[s]) : nil, s < seen.count ? seen[s] : SGL(@"Recently played"), CGSizeMake(150, 150), 34, ^(NSInteger i, CGRect at) {
            NSUInteger which = ((NSUInteger)i + s * 2) % 5;
            [page cover:kinds[which] at:at radius:8];
            words(page, at, names[which], nil);
        });
    page.y += 24;
}

#pragma mark - Your Library

static UIView *kept(SGPreviewCanvas *page, UIView *(^art)(CGRect), NSString *name, NSString *under) {
    UIView *line = [page box:nil at:CGRectMake(0, page.y, kWide, 80) radius:0];
    [page in:line draw:^{
        art(CGRectMake(16, 8, 64, 64));
        [page text:name at:CGRectMake(92, 20, 290, 20) size:16 bold:NO];
        [page note:under at:CGRectMake(92, 42, 290, 17) size:13];
    }];
    page.y += 80;
    return line;
}

void SGRDrawLibrary(SGPreviewCanvas *page) {
    page.opensAt = 46;
    wash(page, SGRKeyLibraryPlayingColour);
    title(page, SGL(@"Library"));
    UIView *pill = [page glassAt:CGRectMake(kWide - 16 - 140, 58, 140, 44) radius:22];
    [page in:pill draw:^{
        [page symbol:@"magnifyingglass" at:CGRectMake(4, 0, 44, 44) size:18 color:UIColor.whiteColor];
        [page symbol:@"plus" at:CGRectMake(50, 0, 44, 44) size:19 color:UIColor.whiteColor];
        [page cover:SGPreviewCoverArtist at:CGRectMake(100, 6, 32, 32) radius:16];
    }];
    CGFloat x = 16;
    for (NSString *name in @[@"Playlists", @"Albums", @"Artists", @"Downloaded"])
        x += [page chip:SGL(name) at:CGPointMake(x, 114) height:32 fill:nil ink:UIColor.whiteColor].bounds.size.width + 8;
    page.y = 158;
    UIImage *hearts = SGRLikedSongsPicture(SGInt(SGRKeyLikedColors, 0), 300);
    UIView *(^liked)(CGRect, CGFloat) = ^UIView *(CGRect at, CGFloat radius) {
        UIView *picture = [page picture:hearts at:at radius:radius];
        for (NSString *key in @[SGRKeyLikedColors, @"Liked Songs colors"]) [page mark:picture as:key];
        return picture;
    };
    BOOL row = [page on:SGRKeyLibraryPinnedRow];
    if (row) {
        // Two and a part of a third, which says that the row goes on.
        UIView *pins = [page box:nil at:CGRectMake(0, page.y, kWide, 196) radius:0];
        [page in:pins draw:^{
            NSArray<NSString *> *names = @[SGL(@"Liked Songs"), @"Late Night Drive", @"Starboy"];
            for (NSInteger i = 0; i < 3; i++) {
                CGRect at = CGRectMake(16 + i * 162, 8, 150, 150);
                if (i) [page cover:i == 1 ? SGPreviewCoverMosaic : SGPreviewCoverStarboy at:at radius:10];
                else liked(at, 10);
                words(page, at, names[(NSUInteger)i], nil);
            }
        }];
        [page mark:pins as:SGRKeyLibraryPinnedRow];
        page.y += 204;
    } else {
        [page gone:SGRKeyLibraryPinnedRow at:page.y];
    }
    [page symbol:@"arrow.up.arrow.down" at:CGRectMake(16, page.y, 22, 36) size:13 color:UIColor.whiteColor];
    [page text:SGL(@"Recents") at:CGRectMake(46, page.y, 200, 36) size:13 bold:NO];
    [page symbol:@"square.grid.2x2" at:CGRectMake(kWide - 44, page.y, 28, 36) size:16 color:UIColor.whiteColor];
    page.y += 40;
    NSString *playlist = SGL(@"Playlist"), *album = [SGL(@"Album") stringByAppendingString:@" • "];
    if (!row) {
        kept(page, ^UIView *(CGRect at) { return liked(at, 6); }, SGL(@"Liked Songs"), playlist);
        kept(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverMosaic at:at radius:6]; }, @"Late Night Drive", playlist);
    }
    kept(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverArtist at:at radius:32]; }, @"Dua Lipa", SGL(@"Artist"));
    kept(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverRadicalOptimism at:at radius:6]; }, @"Radical Optimism", [album stringByAppendingString:@"Dua Lipa"]);
    kept(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverAfterHours at:at radius:6]; }, @"After Hours", [album stringByAppendingString:@"The Weeknd"]);
    kept(page, ^UIView *(CGRect at) { return [page cover:SGPreviewCoverBeauty at:at radius:6]; }, @"Beauty Behind the Madness", [album stringByAppendingString:@"The Weeknd"]);
    page.y += 16;
}

#pragma mark - Search

static UIView *field(SGPreviewCanvas *page, CGRect frame, NSString *typed, NSString *rest) {
    UIView *pane = [page glassAt:frame radius:frame.size.height / 2];
    [page in:pane draw:^{
        [page symbol:@"magnifyingglass" at:CGRectMake(12, 0, 24, frame.size.height) size:16 color:UIColor.whiteColor];
        UILabel *words = [page text:typed at:CGRectMake(44, 0, 200, frame.size.height) size:16 bold:NO];
        if (!rest) {
            words.textColor = SGRPageSecondary();
            return;
        }
        // One line in two grays, so what completes it meets what was typed in every typeface.
        NSMutableAttributedString *line = [[NSMutableAttributedString alloc] initWithString:[typed stringByAppendingString:rest]];
        [line addAttribute:NSForegroundColorAttributeName value:white(0.4) range:NSMakeRange(typed.length, rest.length)];
        words.attributedText = line;
        if (rest.length) [page symbol:@"arrow.right" at:CGRectMake(frame.size.width - 40, 0, 28, frame.size.height) size:15 color:UIColor.whiteColor];
    }];
    return pane;
}

// A search with its results, and under them the page it is started from.
void SGRDrawSearch(SGPreviewCanvas *page) {
    page.opensAt = 46;
    BOOL low = [page on:SGRKeyBottomSearch], completes = [page on:SGRKeySearchCompletion];
    if ([page on:SGRKeySearchResultColor]) {
        [page fade:@[deep(0xA3203A, 0.8), deep(0xA3203A, 0.35), UIColor.blackColor] at:CGRectMake(0, 0, kWide, 560)];
        [page mark:[page box:nil at:CGRectMake(4, 4, kWide - 8, 300) radius:0] as:SGRKeySearchResultColor];
    } else {
        [page gone:SGRKeySearchResultColor at:0];
    }
    __block UIView *typed;
    void (^search)(CGFloat) = ^(CGFloat y) {
        typed = field(page, CGRectMake(16, y, kWide - 108, 48), @"starb", completes ? @"oy" : @"");
        [page text:SGL(@"Cancel") at:CGRectMake(kWide - 80, y, 70, 48) size:16 bold:NO];
        if (completes) [page mark:typed as:SGRKeySearchCompletion];
    };
    page.y = 58;
    if (!low) {
        search(58);
        page.y = 118;
    }
    if (completes) {
        CGFloat x = 16;
        for (NSString *other in @[@"starboy remix", @"starbucks jazz", @"starburst"])
            x += [page chip:other at:CGPointMake(x, page.y) height:34 fill:nil ink:UIColor.whiteColor].bounds.size.width + 8;
        page.y += 46;
    }
    [page gone:SGRKeySearchCompletion at:page.y];
    if ([page on:SGRKeySearchTopCard]) {
        UIView *card = [page glassAt:CGRectMake(16, page.y + 4, kWide - 32, 167) radius:22];
        [page in:card draw:^{
            [page cover:SGPreviewCoverStarboy at:CGRectMake(16, 16, 135, 135) radius:10];
            [page note:SGL(@"Single") at:CGRectMake(167, 22, 190, 16) size:13];
            [page text:@"Starboy" at:CGRectMake(167, 40, 190, 26) size:21 bold:YES];
            [page note:@"The Weeknd, Daft Punk" at:CGRectMake(167, 68, 190, 18) size:14];
            UIView *play = [page box:UIColor.whiteColor at:CGRectMake(167, 111, 98, 40) radius:20];
            [page in:play draw:^{
                [page symbol:@"play.fill" at:CGRectMake(14, 0, 20, 40) size:14 color:UIColor.blackColor];
                [page text:SGL(@"Play") at:CGRectMake(40, 0, 54, 40) size:15 bold:YES].textColor = UIColor.blackColor;
            }];
            [page disc:@"plus" at:CGRectMake(273, 111, 40, 40) size:16 color:UIColor.whiteColor fill:white(0.14)];
            [page disc:@"ellipsis" at:CGRectMake(321, 111, 40, 40) size:16 color:UIColor.whiteColor fill:white(0.14)];
        }];
        [page mark:card as:SGRKeySearchTopCard];
        page.y += 183;
    } else {
        [page gone:SGRKeySearchTopCard at:page.y];
        song(page, SGPreviewCoverStarboy, @"Starboy", @"The Weeknd, Daft Punk");
    }
    song(page, SGPreviewCoverStarboy, @"Starboy", [SGL(@"Album") stringByAppendingString:@" • The Weeknd"]);
    song(page, SGPreviewCoverAfterHours, @"Star Shopping", @"Lil Peep");
    song(page, SGPreviewCoverBeauty, @"Stargirl Interlude", @"The Weeknd, Lana Del Rey");
    if (low) {
        page.y += 14;
        search(page.y);
        [page mark:typed as:SGRKeyBottomSearch];
        page.y += 48;
    } else {
        [page gone:SGRKeyBottomSearch at:58];
    }

    page.y += 20;
    [page box:SGRHairline() at:CGRectMake(0, page.y, kWide, 1) radius:0];
    CGFloat top = page.y + 20;
    [page text:SGL(@"Search") at:CGRectMake(kSide, top, 220, 44) size:32 bold:YES];
    BOOL codes = [page on:SGRKeySearchSpotifyCodes];
    UIView *pill = [page glassAt:CGRectMake(kWide - 16 - (codes ? 92 : 44), top, codes ? 92 : 44, 44) radius:22];
    [page in:pill draw:^{
        if (codes) [page symbol:@"camera" at:CGRectMake(4, 0, 44, 44) size:18 color:UIColor.whiteColor];
        [page cover:SGPreviewCoverArtist at:CGRectMake(codes ? 54 : 6, 6, 32, 32) radius:16];
    }];
    if (codes) [page mark:pill as:SGRKeySearchSpotifyCodes];
    else [page gone:SGRKeySearchSpotifyCodes at:top];
    page.y = top + 58;
    if (!low) {
        field(page, CGRectMake(16, page.y, kWide - 32, 48), SGL(@"Search"), nil);
        page.y += 64;
    }
    static const NSInteger colors[] = {0xB02A5B, 0x12708E, 0x6E4BC9, 0x2F7A4A};
    NSArray<NSString *> *names = @[@"Music", @"Podcasts", @"Audiobooks", @"Concerts"];
    for (NSInteger i = 0; i < 4; i++) {
        CGFloat wide = (kWide - 44) / 2;
        UIView *tile = [page box:deep(colors[i], 0.62) at:CGRectMake(16 + i % 2 * (wide + 12), page.y + i / 2 * 92, wide, 80) radius:16];
        tile.layer.borderWidth = 1;
        tile.layer.borderColor = white(0.16).CGColor;
        [page in:tile draw:^{ [page text:SGL(names[(NSUInteger)i]) at:CGRectMake(16, 12, wide - 32, 22) size:16 bold:YES]; }];
    }
    page.y += 2 * 92 + 12;
}

UIViewController *SGRSearchSettingsPage(NSArray<SGModRow *> *rows) {
    return SGPageWithPreview(@"Search", SGRestartNote, @[SGSection(nil, rows)], nil, ^(SGPreviewCanvas *page) { SGRDrawSearch(page); });
}

#pragma mark - a playlist

void SGRDrawPlaylist(SGPreviewCanvas *page) {
    page.opensAt = 270;
    page.y = cover(page, SGPreviewCoverMosaic, SGPreviewStarboyArtwork, 0x7A3348, NO, nil);
    pinned(page);
    [page middle:[page text:@"Late Night Drive" at:CGRectMake(kSide, page.y, kText, 30) size:24 bold:YES]];
    UILabel *by = [page middle:[page text:@"Alex" at:CGRectMake(kSide, page.y + 32, kText, 20) size:15 bold:NO]];
    by.textColor = SGRAccent();
    [page middle:[page note:@"2h 47m" at:CGRectMake(kSide, page.y + 54, kText, 18) size:13]];
    page.y += 88;
    actions(page);
    page.y += 18;
    // Spotify's row of chips, on Liquid Glass when asked for.
    BOOL glass = [page on:SGRKeyPlaylistGlassChips];
    UIView *chips = [page box:nil at:CGRectMake(12, page.y, 250, 42) radius:0];
    [page in:chips draw:^{
        CGFloat x = 8;
        for (NSString *name in @[@"Add", @"Mix", @"Edit"])
            x += [page chip:SGL(name) at:CGPointMake(x, 5) height:32 fill:glass ? nil : white(0.12) ink:UIColor.whiteColor].bounds.size.width + 8;
    }];
    [page mark:chips as:SGRKeyPlaylistGlassChips];
    page.y += 48;
    BOOL pane = [page on:SGRKeyGlassAddButtons];
    UIView *add = [page box:nil at:CGRectMake(8, page.y, kWide - 16, 60) radius:0];
    [page in:add draw:^{
        UIView *square = pane ? [page glassAt:CGRectMake(12, 6, 48, 48) radius:6] : [page box:white(0.12) at:CGRectMake(12, 6, 48, 48) radius:6];
        [page in:square draw:^{ [page symbol:@"plus" at:square.bounds size:20 color:UIColor.whiteColor]; }];
        [page text:SGL(@"Add songs") at:CGRectMake(72, 0, 260, 60) size:16 bold:NO];
    }];
    [page mark:add as:SGRKeyGlassAddButtons];
    page.y += 60;
    song(page, SGPreviewCoverStarboy, @"Starboy", @"The Weeknd, Daft Punk");
    song(page, SGPreviewCoverRadicalOptimism, @"Houdini", @"Dua Lipa");
    song(page, SGPreviewCoverAfterHours, @"Blinding Lights", @"The Weeknd");
    song(page, SGPreviewCoverBeauty, @"The Hills", @"The Weeknd");
    page.y += 16;
}

#pragma mark - an album

static void video(SGPreviewCanvas *page, SGPreviewCover picture, NSString *name, NSString *artist, CGRect at) {
    [page cover:picture at:at radius:10];
    [page disc:@"play.fill" at:CGRectMake(CGRectGetMidX(at) - 20, CGRectGetMidY(at) - 20, 40, 40) size:15 color:UIColor.whiteColor fill:[UIColor colorWithWhite:0 alpha:0.5]];
    words(page, at, name, artist);
}

void SGRDrawAlbum(SGPreviewCanvas *page) {
    page.opensAt = 250;
    page.y = cover(page, SGPreviewCoverAfterHours, SGPreviewAfterHoursArtwork, 0x8A1E17, [page on:SGRKeyAlbumMotion], SGRKeyAlbumMotion);
    pinned(page);
    BOOL notes = [page on:SGRKeyAlbumNotes];
    [page middle:[page text:@"After Hours" at:CGRectMake(kSide, page.y, kText, 30) size:24 bold:YES]];
    [page middle:[page text:@"The Weeknd" at:CGRectMake(kSide, page.y + 32, kText, 20) size:16 bold:NO]].textColor = SGRAccent();
    [page middle:[page note:notes ? @"R&B/Soul • 2020" : @"2020" at:CGRectMake(kSide, page.y + 54, kText, 18) size:13]];
    page.y += 88;
    actions(page);
    page.y += 16;
    if (notes) {
        UILabel *note = [page note:@"A neon-lit night of heartbreak, set to synths straight out of the ’80s." at:CGRectMake(kSide, page.y, kText, 40) size:14];
        note.numberOfLines = 2;
        [page mark:note as:SGRKeyAlbumNotes];
        page.y += 48;
    } else {
        [page gone:SGRKeyAlbumNotes at:page.y];
    }
    BOOL numbers = [page on:SGRKeyAlbumTrackNumbers], counts = [page on:SGRKeyAlbumPlayCounts], artists = [page on:SGRKeyAlbumHideTrackArtists];
    NSArray<NSArray<NSString *> *> *songs = @[@[@"1", @"Alone Again", @"412,870,116"], @[@"7", @"Heartless", @"1,486,203,951"],
                                              @[@"9", @"Blinding Lights", @"5,214,667,038"], @[@"10", @"In Your Eyes", @"1,102,934,420"]];
    CGFloat top = page.y, x = numbers ? 52 : kSide, tall = counts || artists ? 61 : 52;
    for (NSArray<NSString *> *track in songs) {
        if (numbers) [page middle:[page note:track[0] at:CGRectMake(14, page.y, 28, tall) size:15]];
        [page text:track[1] at:CGRectMake(x, page.y + (counts || artists ? 10 : 0), 260, counts || artists ? 20 : tall) size:16 bold:NO];
        NSString *under = artists && counts ? [@"The Weeknd • " stringByAppendingString:track[2]] : counts ? track[2] : artists ? @"The Weeknd" : nil;
        if (under) [page note:under at:CGRectMake(x, page.y + 32, 290, 17) size:13];
        [page symbol:@"ellipsis" at:CGRectMake(kWide - 48, page.y, 28, tall) size:16 color:SGRPageSecondary()];
        page.y += tall;
        hairline(page, x);
    }
    UIView *list = [page box:nil at:CGRectMake(x - 8, top, 300, page.y - top) radius:0];
    for (NSString *key in @[SGRKeyAlbumPlayCounts, SGRKeyAlbumHideTrackArtists]) {
        if ([page on:key]) [page mark:list as:key];
        else [page gone:key at:top];
    }
    if (numbers) [page mark:[page box:nil at:CGRectMake(10, top, 36, page.y - top) radius:0] as:SGRKeyAlbumTrackNumbers];
    else [page gone:SGRKeyAlbumTrackNumbers at:top];

    shelf(page, SGRKeyAlbumHideMoreBy, [page nameOf:SGRKeyAlbumHideMoreBy], CGSizeMake(150, 150), 50, ^(NSInteger i, CGRect at) {
        if (i < 2) [page cover:i ? SGPreviewCoverBeauty : SGPreviewCoverStarboy at:at radius:8];
        else [page blank:@"music.note" color:0x3A4658 at:at radius:8];
        words(page, at, i ? i == 1 ? @"Beauty Behind the Madness" : @"Dawn FM" : @"Starboy", i ? i == 1 ? @"2015" : @"2022" : @"2016");
    });
    shelf(page, SGRKeyAlbumHideVideos, [page nameOf:SGRKeyAlbumHideVideos], CGSizeMake(230, 130), 50, ^(NSInteger i, CGRect at) {
        video(page, i ? SGPreviewCoverStarboy : SGPreviewCoverAfterHours, i ? @"Starboy" : @"Blinding Lights", @"The Weeknd", at);
    });
    shelf(page, SGRKeyAlbumHideConcerts, [page nameOf:SGRKeyAlbumHideConcerts], CGSizeMake(230, 76), 8, ^(NSInteger i, CGRect at) {
        UIView *night = [page box:white(0.1) at:at radius:14];
        [page in:night draw:^{
            [page middle:[page text:i ? @"22" : @"14" at:CGRectMake(8, 0, 48, 76) size:24 bold:YES]];
            [page text:i ? @"Paris" : @"London" at:CGRectMake(64, 18, 158, 20) size:16 bold:NO];
            [page note:i ? @"Stade de France" : @"Wembley Stadium" at:CGRectMake(64, 39, 158, 17) size:13];
        }];
    });
    shelf(page, SGRKeyAlbumHideMerch, [page nameOf:SGRKeyAlbumHideMerch], CGSizeMake(130, 130), 8, ^(NSInteger i, CGRect at) {
        NSString *glyphs[] = {@"tshirt.fill", @"opticaldisc", @"bag.fill"};
        [page blank:glyphs[i % 3] color:(const NSInteger[]){0x4A4A4E, 0x8A1E17, 0x28474F}[i % 3] at:at radius:10];
    });
    shelf(page, SGRKeyAlbumHideYouMightLike, [page nameOf:SGRKeyAlbumHideYouMightLike], CGSizeMake(150, 150), 50, ^(NSInteger i, CGRect at) {
        if (i) [page blank:@"music.note" color:i == 1 ? 0x5B3F6E : 0x2F5B46 at:at radius:8];
        else [page cover:SGPreviewCoverRadicalOptimism at:at radius:8];
        words(page, at, i ? i == 1 ? @"Nightcall" : @"Discovery" : @"Radical Optimism", i ? i == 1 ? @"Kavinsky" : @"Daft Punk" : @"Dua Lipa");
    });
    shelf(page, SGRKeyAlbumHideOther, [page nameOf:SGRKeyAlbumHideOther], CGSizeMake(150, 150), 8, ^(NSInteger i, CGRect at) {
        [page box:white(0.1) at:at radius:8];
    });
    page.y += 24;
}

#pragma mark - an artist

void SGRDrawArtist(SGPreviewCanvas *page) {
    page.opensAt = 220;
    const NSInteger color = 0x8A5238;
    page.pageColor = deep(color, 0.3);
    [page fade:@[deep(color, 0.75), deep(color, 0.55), deep(color, 0.3)] at:CGRectMake(0, 0, kWide, 1000)];
    UIView *photo = [page cover:SGPreviewCoverArtist at:CGRectMake(0, 0, kWide, 470) radius:0];
    CAGradientLayer *mask = [CAGradientLayer layer];
    mask.frame = photo.bounds;
    mask.colors = @[(id)UIColor.blackColor.CGColor, (id)UIColor.blackColor.CGColor, (id)UIColor.clearColor.CGColor];
    mask.locations = @[@0, @0.55, @1];
    photo.layer.mask = mask;
    pinned(page);
    if ([page on:SGRKeyArtistLogo]) {
        // The shape of a logo: an artist's own is Apple Music's picture, which only their page has.
        UILabel *logo = [page middle:[page text:@"dua lipa" at:CGRectMake(40, 346, kWide - 80, 70) size:76 bold:YES]];
        logo.font = [UIFont systemFontOfSize:76 weight:UIFontWeightBlack];
        logo.minimumScaleFactor = 0.5;
        logo.baselineAdjustment = UIBaselineAdjustmentAlignCenters;
        [page mark:logo as:SGRKeyArtistLogo];
    } else {
        [page middle:[page text:@"Dua Lipa" at:CGRectMake(kSide, 360, kText, 50) size:40 bold:YES]];
        [page gone:SGRKeyArtistLogo at:360];
    }
    [page middle:[page note:SGL(@"78.6M monthly listeners") at:CGRectMake(kSide, 418, kText, 20) size:14]];
    [page disc:@"info" at:CGRectMake(kWide / 2 - 108, 462, 48, 48) size:19 color:UIColor.whiteColor fill:white(0.14)];
    [page disc:@"play.fill" at:CGRectMake(kWide / 2 - 36, 450, 72, 72) size:28 color:UIColor.blackColor fill:UIColor.whiteColor];
    [page disc:@"plus" at:CGRectMake(kWide / 2 + 60, 462, 48, 48) size:20 color:UIColor.whiteColor fill:white(0.14)];
    page.y = 536;
    if ([page on:SGRKeyArtistHideTabs]) {
        UIView *tabs = [page box:nil at:CGRectMake(12, page.y, 280, 44) radius:0];
        [page in:tabs draw:^{
            CGFloat x = 8;
            for (NSString *name in @[@"Music", @"Video", @"Merch"]) {
                BOOL chosen = x == 8;
                UILabel *label = [page text:SGL(name) at:CGRectMake(x, 8, 80, 24) size:15 bold:YES];
                [label sizeToFit];
                CGFloat wide = MIN(80, ceil(label.bounds.size.width));
                if (chosen) [page box:SGRAccent() at:CGRectMake(x, 36, wide, 2) radius:1];
                else label.textColor = SGRPageSecondary();
                x += wide + 20;
            }
        }];
        [page mark:tabs as:SGRKeyArtistHideTabs];
        page.y += 40;
    } else {
        [page gone:SGRKeyArtistHideTabs at:page.y];
    }
    if ([page on:SGRKeyArtistHideCountdown]) {
        page.y += 16;
        UIView *card = [page box:white(0.1) at:CGRectMake(16, page.y, kWide - 32, 96) radius:18];
        [page in:card draw:^{
            [page blank:@"calendar" color:0x7A3A66 at:CGRectMake(12, 12, 72, 72) radius:8];
            [page text:@"06 : 14 : 32 : 08" at:CGRectMake(98, 20, 190, 26) size:20 bold:YES];
            [page note:[page nameOf:SGRKeyArtistHideCountdown] at:CGRectMake(98, 50, 190, 18) size:13];
            [page disc:@"plus" at:CGRectMake(kWide - 32 - 56, 26, 44, 44) size:18 color:UIColor.blackColor fill:UIColor.whiteColor];
        }];
        [page mark:card as:SGRKeyArtistHideCountdown];
        page.y += 96;
    } else {
        [page gone:SGRKeyArtistHideCountdown at:page.y];
    }
    heading(page, SGL(@"Popular"));
    NSArray<NSArray<NSString *> *> *songs = @[@[@"Houdini", @"1,204,118,402"], @[@"Training Season", @"861,930,275"], @[@"Illusion", @"512,406,118"]];
    for (NSUInteger i = 0; i < songs.count; i++) {
        [page note:@(i + 1).stringValue at:CGRectMake(kSide, page.y, 20, 60) size:15];
        [page cover:SGPreviewCoverRadicalOptimism at:CGRectMake(46, page.y + 6, 48, 48) radius:6];
        [page text:songs[i][0] at:CGRectMake(106, page.y + 11, 220, 20) size:16 bold:NO];
        [page note:songs[i][1] at:CGRectMake(106, page.y + 32, 220, 17) size:13];
        [page symbol:@"ellipsis" at:CGRectMake(kWide - 48, page.y, 28, 60) size:16 color:SGRPageSecondary()];
        page.y += 60;
        hairline(page, 106);
    }
    if ([page on:SGRKeyArtistHidePick]) {
        CGFloat top = page.y;
        heading(page, [page nameOf:SGRKeyArtistHidePick]);
        [page cover:SGPreviewCoverRadicalOptimism at:CGRectMake(kSide, page.y, 88, 88) radius:8];
        [page text:@"Radical Optimism" at:CGRectMake(122, page.y + 22, 260, 20) size:16 bold:NO];
        [page note:SGL(@"Album") at:CGRectMake(122, page.y + 45, 260, 18) size:13];
        page.y += 92;
        [page mark:[page box:nil at:CGRectMake(8, top + 18, kWide - 16, page.y - top - 14) radius:0] as:SGRKeyArtistHidePick];
    } else {
        [page gone:SGRKeyArtistHidePick at:page.y];
    }
    shelf(page, SGRKeyArtistHideVideos, [page nameOf:SGRKeyArtistHideVideos], CGSizeMake(230, 130), 50, ^(NSInteger i, CGRect at) {
        video(page, i ? SGPreviewCoverArtist : SGPreviewCoverRadicalOptimism, i ? @"Illusion" : @"Houdini", @"Dua Lipa", at);
    });
    if ([page on:SGRKeyArtistHideAbout]) {
        CGFloat top = page.y;
        heading(page, [page nameOf:SGRKeyArtistHideAbout]);
        UIView *about = [page cover:SGPreviewCoverArtist at:CGRectMake(16, page.y, kWide - 32, 230) radius:20];
        [page in:about draw:^{
            [page fade:@[UIColor.clearColor, [UIColor colorWithWhite:0 alpha:0.7]] at:CGRectMake(0, 100, kWide - 32, 130)];
            [page text:SGL(@"78.6M monthly listeners") at:CGRectMake(18, 186, kWide - 68, 24) size:16 bold:YES];
        }];
        page.y += 230;
        [page mark:[page box:nil at:CGRectMake(8, top + 18, kWide - 16, page.y - top - 12) radius:0] as:SGRKeyArtistHideAbout];
    } else {
        [page gone:SGRKeyArtistHideAbout at:page.y];
    }
    page.y += 24;
}

#pragma mark - Appearance

void SGRDrawAppearance(SGPreviewCanvas *page) {
    page.opensAt = 380;
    UIColor *accent = SGColorRGB(SGRAccentRGB());
    page.material = ^UIVisualEffect *{
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
        if (@available(iOS 26.0, *)) {
            UIGlassEffect *glass = [UIGlassEffect effectWithStyle:SGRGlassStyle() == 1 ? UIGlassEffectStyleClear : UIGlassEffectStyleRegular];
            if (SGFlag(SGRKeyGlassTint, NO)) glass.tintColor = [accent colorWithAlphaComponent:0.2];
            return glass;
        }
#endif
        return [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark];
    };
    page.y = cover(page, SGPreviewCoverStarboy, SGPreviewStarboyArtwork, 0xA3203A, NO, @"Album and playlist covers");
    pinned(page);
    [page middle:[page text:@"Starboy" at:CGRectMake(kSide, page.y, kText, 30) size:24 bold:YES]];
    UILabel *by = [page middle:[page text:@"The Weeknd" at:CGRectMake(kSide, page.y + 32, kText, 22) size:16 bold:NO]];
    by.textColor = accent;
    [page mark:[page box:nil at:CGRectMake(100, page.y - 4, kWide - 200, 62) radius:0] as:@"Font"];
    page.y += 70;
    actions(page);
    page.y += 14;
    // A song that is saved, one that is not, and one by an AI artist.
    SGRSaveLook look = SGRSaveLookPicked();
    NSString *saved = look == SGRSaveLookStar ? @"star.fill" : look == SGRSaveLookPlain ? @"checkmark" : @"checkmark.circle.fill";
    NSString *add = look == SGRSaveLookStar ? @"star" : look == SGRSaveLookPlain ? @"plus" : @"plus.circle";
    UIView *first = song(page, SGPreviewCoverStarboy, @"Starboy", @"The Weeknd, Daft Punk");
    [page in:first draw:^{ [page mark:[page symbol:saved at:CGRectMake(kWide - 92, 8, 40, 44) size:19 color:accent] as:@"Save button"]; }];
    BOOL badge = [page on:SGKeyAIBadges];
    UIView *second = song(page, SGPreviewCoverBeauty, @"Neon Dreams", badge ? @"" : @"Synth Parade");
    [page in:second draw:^{
        [page symbol:add at:CGRectMake(kWide - 92, 8, 40, 44) size:19 color:SGRPageSecondary()];
        if (!badge) return;
        [page chip:@"AI" at:CGPointMake(80, 32) height:17 fill:white(0.2) ink:UIColor.whiteColor];
        [page note:@"Synth Parade" at:CGRectMake(114, 32, 190, 17) size:13];
    }];
    [page mark:second as:SGKeyAIBadges];
    page.y += 12;
    // The foot of the player: the accent on the device button, and whose icons the row has.
    UIView *pane = [page glassAt:CGRectMake(21, page.y, kWide - 42, 56) radius:28];
    BOOL own = [page on:SGRKeyPlayerSpotifyIcons];
    [page in:pane draw:^{
        CGFloat third = (kWide - 42) / 3;
        [page symbol:own ? @"text.bubble" : @"quote.bubble" at:CGRectMake(0, 0, third, 56) size:20 color:UIColor.whiteColor];
        if (own) [page devicesAt:CGRectMake(third, 0, third, 56) color:accent];
        else [page symbol:@"airplayaudio" at:CGRectMake(third, 0, third, 56) size:20 color:accent];
        [page symbol:own ? @"line.3.horizontal" : @"list.bullet" at:CGRectMake(2 * third, 0, third, 56) size:20 color:UIColor.whiteColor];
    }];
    for (NSString *key in @[SGRKeyPlayerSpotifyIcons, @"Glass", SGRKeyGlassTint, SGRKeyGlassTouch, @"Accent color"]) [page mark:pane as:key];
    page.y += 72;
}

#pragma mark - the mini player

void SGRDrawMiniPlayer(SGPreviewCanvas *page, CGFloat wide) {
    BOOL compact = [page on:SGRKeyBarCompact], round = SGInt(SGRKeyBarArtworkShape, SGRBarSlim(nil) ? SGRBarArtworkShapeRoundedSquare : SGRBarArtworkShapeCircle) == SGRBarArtworkShapeCircle;
    CGFloat tall = compact ? 48 : 56, side = compact ? 32 : 40, edge = (tall - side) / 2;
    CGRect frame = CGRectMake((SGPreviewPageWidth - wide) / 2, page.y + 56 - tall, wide, tall);
    UIView *bar = [page glassAt:frame radius:tall / 2];
    [page in:bar draw:^{
        if ([page on:SGRKeyBarDim]) [page box:[UIColor colorWithWhite:0 alpha:0.35] at:bar.bounds radius:0];
        CGFloat left = round ? edge : edge + 6;
        UIView *art = [page cover:SGPreviewCoverBeauty at:CGRectMake(left, edge, side, side) radius:round ? side / 2 : 8];
        if ([page on:SGRKeyBarMotion]) [page move:art];
        for (NSString *key in @[SGRKeyBarArtworkShape, @"Artwork shape", SGRKeyBarMotion]) [page mark:art as:key];
        __block CGFloat x = wide - 8;
        UIView *(^button)(NSString *, NSString *) = ^UIView *(NSString *glyph, NSString *key) {
            if (key && ![page on:key]) return nil;
            x -= 40;
            UIView *slot = [page box:nil at:CGRectMake(x, (tall - 40) / 2, 40, 40) radius:0];
            [page in:slot draw:^{
                if (glyph) [page symbol:glyph at:slot.bounds size:compact ? 17 : 19 color:UIColor.whiteColor];
                else [page devicesAt:slot.bounds color:UIColor.whiteColor];
            }];
            if (key) [page mark:slot as:key];
            return slot;
        };
        button(@"forward.fill", SGRKeyBarNextButton);
        button(@"play.fill", nil);
        button(@"plus.circle", SGRHideBarLike);
        button(nil, SGRHideBarConnect);
        CGFloat start = left + side + 10;
        [page text:@"The Hills" at:CGRectMake(start, tall / 2 - 18, x - start - 4, 18) size:14 bold:YES];
        [page note:@"The Weeknd" at:CGRectMake(start, tall / 2, x - start - 4, 16) size:12];
        if ([page on:SGRKeyBarProgress]) {
            UIView *line = [page box:nil at:CGRectMake(24, tall - 6, wide - 48, 6) radius:0];
            [page in:line draw:^{
                [page box:white(0.2) at:CGRectMake(0, 3, wide - 48, 2) radius:1];
                [page box:UIColor.whiteColor at:CGRectMake(0, 3, (wide - 48) * 0.36, 2) radius:1];
            }];
            [page mark:line as:SGRKeyBarProgress];
        }
    }];
    for (NSString *key in @[SGRKeyBarCompact, SGRKeyBarDim]) [page mark:bar as:key];
    for (NSString *key in @[SGRKeyBarNextButton, SGRHideBarLike, SGRHideBarConnect, SGRKeyBarProgress]) [page gone:key at:frame.origin.y];
}
