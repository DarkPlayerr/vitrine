#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Redesigned/Kit/SGRMiniatures.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Library.h"
#import "Redesigned/SettingsPreview/RedesignedPages.h"

UIViewController *SGRLibrarySettingsPage(void) {
    SGModRow *pinned = SGOptionRow(@"Pinned items in a row", @"Large covers above the list in Your Library, scrolled sideways", SGRKeyLibraryPinnedRow);
    pinned.visible = ^BOOL { return SGRLibraryPinnedRowAvailable(); };
    SGModRow *liked = SGAppliesAtOnce(SGPictureRow(@"Liked Songs colors",
        @[@"Spotify", @"Sunset", @"Ocean", @"Forest", @"Berry", @"Graphite", @"Accent"],
        ^NSInteger { return SGInt(SGRKeyLikedColors, 0); },
        ^(NSInteger index) {
            UIImage *before = SGRLikedSongsCover();
            SGSetInt(SGRKeyLikedColors, index);
            SGRLikedSongsCoverChanged();
            SGRLikedCoversChanged(before, SGRLikedSongsCover());
        },
        // The cover is square and the card is not: drawn square, the card cuts its sides.
        ^UIImage *(NSInteger index, CGSize size) { return SGRLikedSongsPicture(index, size.height); }));
    return SGPageWithPreview(@"Library", SGRestartNote, @[
        SGSection(nil, @[
            SGRWithLooks(SGOptionRow(@"Playing song's color", @"Your Library takes the color of the song in the player", SGRKeyLibraryPlayingColour),
                         SGRMiniatureLibrary, SGRMiniatureLibraryColor),
            pinned,
            liked,
        ]),
    ], @"To move a pinned item in Your Library, hold it until it lifts, then drag right away. The order stays on this device.", ^(SGPreviewCanvas *page) { SGRDrawLibrary(page); });
}
