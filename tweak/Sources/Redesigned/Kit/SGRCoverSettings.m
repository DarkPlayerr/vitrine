#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "SGRHeaderInfo.h"
#import "SGRMiniatures.h"

// Full bleed covers and the CD cover (SGRHeaderInfo.h) as the three looks it chooses between: the square cover, the
// full width one, and the square with a CD or a vinyl record beside it.
static NSInteger coverLook(void) {
    if (SGHidden(SGRKeyAlbumDisc)) return SGHidden(SGRKeyDiscVinyl) ? 3 : 2;
    return SGEnabled(SGRKeyFullBleedCovers) ? 1 : 0;
}

SGModRow *SGRCoverAppearanceRow(void) {
    SGModRow *row = SGPictureRow(@"Album and playlist covers", @[@"Square", @"Full width", @"CD cover", @"Vinyl"], ^NSInteger { return coverLook(); },
                                 ^(NSInteger index) {
        BOOL disc = index >= 2, vinyl = index == 3, fullBleed = index == 1;
        if (SGHidden(SGRKeyDiscVinyl) != vinyl) SGSetEnabled(SGRKeyDiscVinyl, vinyl);
        if (SGHidden(SGRKeyAlbumDisc) != disc) SGSetEnabled(SGRKeyAlbumDisc, disc);
        if (SGEnabled(SGRKeyFullBleedCovers) != fullBleed) SGSetEnabled(SGRKeyFullBleedCovers, fullBleed);
    }, ^UIImage *(NSInteger index, CGSize size) {
        SGRMiniature looks[] = {SGRMiniatureSquareCover, SGRMiniatureFullCover, SGRMiniatureDiscCover, SGRMiniatureVinylCover};
        return SGRMiniatureImage(looks[index], size);
    });
    row.pictureSize = CGSizeMake(72, 96);
    row.picturesLead = YES;
    row.subtitle = @"An animated cover still fills the top";
    row.searchTerms = @[@"Cover", @"Full bleed covers", @"CD cover", @"Vinyl"];   // its names before
    return row;
}
