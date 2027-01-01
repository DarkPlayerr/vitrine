#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Redesigned/SettingsPreview/RedesignedPages.h"
#import "Playlist.h"

// The cover's look is on the Appearance page, as it is an album's too.
UIViewController *SGRPlaylistSettingsPage(void) {
    SGModRow *chips = SGOptionRow(@"Glass playlist chips", @"Liked Songs' genres and a playlist's Add, Mix and Edit on Liquid Glass", SGRKeyPlaylistGlassChips);
    SGModRow *add = SGOptionRow(@"Glass add buttons", @"Add songs in a playlist and Import in Local Files on Liquid Glass", SGRKeyGlassAddButtons);
    chips.visible = add.visible = ^BOOL { return SGRedesignAvailable(); };
    return SGPageWithPreview(@"Playlists", SGRestartNote, @[SGSection(nil, @[chips, add])], nil, ^(SGPreviewCanvas *page) { SGRDrawPlaylist(page); });
}
