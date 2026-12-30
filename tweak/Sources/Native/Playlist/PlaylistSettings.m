#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Shared/SettingsPreview/ScreenPreview.h"
#import "Playlist.h"

static UIView *playlistPreview(NSInteger context, NSArray<SGModRow *> *rows) {
    if (context == 0) {
        NSMutableArray *head = [NSMutableArray array];
        if (SGPreviewShown(rows, SGHidePlaylistArtwork, YES)) {
            UIView *art = SGPreviewArt(78, SGPreviewShown(rows, SGKeyPlaylistBackdrop, NO) ? 1 : 0, @"music.note.list");
            art.accessibilityIdentifier = SGHidePlaylistArtwork; [head addObject:art];
        }
        NSMutableArray *info = [NSMutableArray arrayWithObject:SGPreviewLabel(@"Evening mix", 20, UIFontWeightBold, UIColor.whiteColor)];
        NSArray *keys = @[SGHidePlaylistDescription, SGHidePlaylistCreator, SGHidePlaylistLength];
        NSArray *labels = @[SGL(@"Description"), SGL(@"Creator and collaborators"), SGL(@"Length and saves")];
        for (NSUInteger i=0; i<keys.count; i++) if (SGPreviewShown(rows, keys[i], YES)) {
            UIView *label = SGPreviewLabel(labels[i], 12, UIFontWeightRegular, SGPreviewSecondary()); label.accessibilityIdentifier = keys[i]; [info addObject:label];
        }
        [head addObject:SGPreviewStack(info, UILayoutConstraintAxisVertical, 5)];
        UIStackView *header = SGPreviewStack(head, UILayoutConstraintAxisHorizontal, 12);
        if (SGPreviewShown(rows, SGKeyPlaylistBackdrop, NO)) {
            header.backgroundColor = SGColorRGB(0x37536F); header.layer.cornerRadius = 12;
            header.layoutMarginsRelativeArrangement = YES; header.layoutMargins = UIEdgeInsetsMake(8, 8, 8, 8);
        }
        header.accessibilityIdentifier = SGKeyPlaylistBackdrop;
        return SGPreviewStack(@[header, SGPreviewTile(SGL(@"Play"), @"play.fill", nil)], UILayoutConstraintAxisVertical, 12);
    }
    NSMutableArray *items = [NSMutableArray array];
    NSArray *keys = context == 1 ? @[SGHidePlaylistVideo, SGHidePlaylistAddTo, SGHidePlaylistDownload, SGHidePlaylistShare, SGHidePlaylistMore] : @[SGHidePlaylistPills, SGHidePlaylistFind];
    NSArray *icons = context == 1 ? @[@"play.rectangle", @"plus.circle", @"arrow.down.circle", @"square.and.arrow.up", @"ellipsis"] : @[@"capsule", @"magnifyingglass"];
    for (SGModRow *row in rows) {
        NSUInteger i = [keys indexOfObject:row.key ?: @""];
        if (i != NSNotFound && SGPreviewShown(rows, row.key, YES)) [items addObject:SGPreviewTile(SGL(row.title), icons[i], row.key)];
    }
    if (context == 2) for (NSUInteger i=0; i<2; i++) [items addObject:SGPreviewStack(@[SGPreviewArt(30, i, @"music.note"), SGPreviewLabel(i ? @"Sol" : @"Dawn", 14, UIFontWeightSemibold, UIColor.whiteColor), SGPreviewIcon(@"ellipsis", SGPreviewSecondary(), 16)], UILayoutConstraintAxisHorizontal, 8)];
    if (!items.count) [items addObject:SGPreviewLabel(SGL(@"None"), 14, UIFontWeightRegular, SGPreviewSecondary())];
    return SGPreviewStack(items, UILayoutConstraintAxisVertical, 6);
}

UIViewController *SGPlaylistSettingsPage(void) {
    NSArray *sections = @[
        SGSection(@"Header", @[
            SGOptionRow(@"Artwork background", nil, SGKeyPlaylistBackdrop),
            SGShownRow(@"Cover artwork", nil, SGHidePlaylistArtwork),
            SGShownRow(@"Description", nil, SGHidePlaylistDescription),
            SGShownRow(@"Creator and collaborators", nil, SGHidePlaylistCreator),
            SGShownRow(@"Length and saves", nil, SGHidePlaylistLength),
        ]),
        SGSection(@"Buttons", @[
            SGShownRow(@"Video", nil, SGHidePlaylistVideo),
            SGShownRow(@"Add to library", nil, SGHidePlaylistAddTo),
            SGShownRow(@"Download", nil, SGHidePlaylistDownload),
            SGShownRow(@"Share", nil, SGHidePlaylistShare),
            SGFormerly(SGShownRow(@"More options", nil, SGHidePlaylistMore), @"More"),
        ]),
        SGSection(@"Above the tracks", @[
            SGShownRow(@"Curation pills", nil, SGHidePlaylistPills),
            SGShownRow(@"Find and sort bar", nil, SGHidePlaylistFind),
        ]),
    ];
    return SGScreenPreviewPage(@"Playlists", nil, sections, nil, @[@"Header", @"Buttons", @"Tracks"], @[@0,@1,@2], ^UIView *(NSInteger context, NSArray<SGModRow *> *rows) {
        return playlistPreview(context, rows);
    });
}
