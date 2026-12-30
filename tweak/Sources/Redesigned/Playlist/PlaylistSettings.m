#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Shared/SettingsPreview/ScreenPreview.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Playlist.h"

static UIView *coverScene(void) {
    BOOL disc = SGHidden(SGRKeyAlbumDisc), vinyl = SGHidden(SGRKeyDiscVinyl), full = !disc && SGEnabled(SGRKeyFullBleedCovers);
    UIView *art = SGPreviewArt(82, 1, @"music.note.list");
    if (full) {
        for (NSLayoutConstraint *c in art.constraints) if (c.firstAttribute == NSLayoutAttributeWidth && c.firstItem == art && !c.secondItem) c.active = NO;
        return art;
    }
    if (disc) {
        UIView *record = SGPreviewIcon(vinyl ? @"record.circle" : @"opticaldisc", UIColor.whiteColor, 68);
        return SGPreviewStack(@[art, record], UILayoutConstraintAxisHorizontal, -16);
    }
    return art;
}
static UIView *preview(NSInteger context) {
    if (!context) {
        UIView *art = coverScene(); art.accessibilityIdentifier = @"Album and playlist covers";
        UIStackView *info = SGPreviewStack(@[SGPreviewLabel(@"Evening mix", 20, UIFontWeightBold, UIColor.whiteColor),
            SGPreviewLabel(@"Nova", 12, UIFontWeightMedium, SGPreviewSecondary()), SGPreviewTile(SGL(@"Play"), @"play.fill", nil)], UILayoutConstraintAxisVertical, 5);
        BOOL full = !SGHidden(SGRKeyAlbumDisc) && SGEnabled(SGRKeyFullBleedCovers);
        if (full) {
            UIStackView *title = SGPreviewStack(@[SGPreviewLabel(@"Evening mix", 20, UIFontWeightBold, UIColor.whiteColor), SGPreviewIcon(@"play.circle.fill", UIColor.whiteColor, 28)], UILayoutConstraintAxisHorizontal, 8);
            return SGPreviewStack(@[art, title, SGPreviewTile(SGL(@"Find and sort bar"), @"magnifyingglass", nil)], UILayoutConstraintAxisVertical, 8);
        }
        return SGPreviewStack(@[SGPreviewStack(@[art, info], UILayoutConstraintAxisHorizontal, 12), SGPreviewTile(SGL(@"Find and sort bar"), @"magnifyingglass", nil)], UILayoutConstraintAxisVertical, 12);
    }
    BOOL glass = SGHidden(SGRKeyPlaylistGlassChips), add = SGHidden(SGRKeyGlassAddButtons);
    UIStackView *chips = SGPreviewStack(@[SGPreviewTile(SGL(@"Add"), @"plus", nil), SGPreviewTile(SGL(@"Edit"), @"pencil", nil)], UILayoutConstraintAxisHorizontal, 8);
    chips.distribution = UIStackViewDistributionFillEqually; chips.accessibilityIdentifier = SGRKeyPlaylistGlassChips;
    if (glass) for (UIView *v in chips.arrangedSubviews) { v.layer.cornerRadius = 12; v.backgroundColor = [UIColor colorWithWhite:1 alpha:0.22]; }
    UIView *addRow = SGPreviewTile(SGL(@"Add songs"), @"plus", SGRKeyGlassAddButtons);
    if (add) { addRow.layer.cornerRadius = 12; addRow.backgroundColor = [UIColor colorWithWhite:1 alpha:0.22]; }
    NSMutableArray *list = [NSMutableArray arrayWithObjects:chips, addRow, nil];
    for (NSUInteger i=0;i<2;i++) [list addObject:SGPreviewStack(@[SGPreviewArt(34, i, @"music.note"), SGPreviewLabel(i ? @"Afterglow" : @"Dawn", 14, UIFontWeightSemibold, UIColor.whiteColor), SGPreviewIcon(@"ellipsis", SGPreviewSecondary(), 16)], UILayoutConstraintAxisHorizontal, 8)];
    return SGPreviewStack(list, UILayoutConstraintAxisVertical, 7);
}

UIViewController *SGRPlaylistSettingsPage(void) {
    SGModRow *cover = SGRCoverAppearanceRow();
    SGModRow *chips = SGOptionRow(@"Glass playlist chips", @"Liked Songs' genres and a playlist's Add, Mix and Edit on Liquid Glass", SGRKeyPlaylistGlassChips);
    SGModRow *add = SGOptionRow(@"Glass add buttons", @"Add songs in a playlist and Import in Local Files on Liquid Glass", SGRKeyGlassAddButtons);
    chips.visible = add.visible = ^BOOL { return SGRedesignAvailable(); };
    NSArray *sections = @[SGSection(@"Header", @[cover]), SGSection(@"Tracks", @[chips, add])];
    return SGScreenPreviewPage(@"Playlists", SGRestartNote, sections, nil, @[@"Header", @"Tracks"], @[@0,@1], ^UIView *(NSInteger context, NSArray<SGModRow *> *rows) { return preview(context); });
}
