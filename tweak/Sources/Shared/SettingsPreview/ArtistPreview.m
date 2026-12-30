#import "ArtistPreview.h"
#import "Core/SGCore.h"

static UIView *roundPlay(BOOL redesigned) {
    UIView *play = [UIView new];
    SGPreviewWidth(play, 36); SGPreviewHeight(play, 36);
    play.backgroundColor = redesigned ? UIColor.whiteColor : SGColorRGB(0x1ED760);
    play.layer.cornerRadius = 18;
    UIView *glyph = SGPreviewIcon(@"play.fill", UIColor.blackColor, 17);
    glyph.translatesAutoresizingMaskIntoConstraints = NO; [play addSubview:glyph];
    [NSLayoutConstraint activateConstraints:@[[glyph.centerXAnchor constraintEqualToAnchor:play.centerXAnchor], [glyph.centerYAnchor constraintEqualToAnchor:play.centerYAnchor]]];
    return play;
}
UIView *SGArtistPreview(BOOL redesigned, NSInteger context, NSArray<SGModRow *> *rows, NSArray<NSString *> *keys) {
    if (context == 0) {
        BOOL logo = redesigned && SGPreviewShown(rows, keys[0], YES);
        BOOL fade = !redesigned && SGPreviewShown(rows, keys[0], NO);
        UIView *art = SGPreviewArt(85, fade ? 1 : 3, @"person.fill");
        art.layer.cornerRadius = 42.5; art.accessibilityIdentifier = keys[0];
        UILabel *name = SGPreviewLabel(@"NOVA", 27, UIFontWeightHeavy, UIColor.whiteColor);
        if (logo) name.font = [UIFont boldSystemFontOfSize:30], name.transform = CGAffineTransformMake(1, 0, -0.15, 1, 0, 0);
        name.accessibilityIdentifier = redesigned ? keys[0] : @"artist-name";
        NSMutableArray *nameRow = [NSMutableArray arrayWithObject:name];
        if (!redesigned && SGPreviewShown(rows, keys[5], YES)) {
            UIView *badge = SGPreviewIcon(@"checkmark.seal.fill", UIColor.systemCyanColor, 16); badge.accessibilityIdentifier = keys[5]; [nameRow addObject:badge];
        }
        [nameRow addObject:[UIView new]];
        NSMutableArray *info = [NSMutableArray arrayWithObject:SGPreviewStack(nameRow, UILayoutConstraintAxisHorizontal, 6)];
        if (redesigned || SGPreviewShown(rows, keys[6], YES)) {
            UILabel *listeners = SGPreviewLabel(SGL(@"Monthly listeners"), 12, UIFontWeightRegular, SGPreviewSecondary());
            if (!redesigned) listeners.accessibilityIdentifier = keys[6]; [info addObject:listeners];
        }
        NSMutableArray *controls = [NSMutableArray array];
        NSArray *icons = @[@"play.rectangle", @"person.badge.plus", @"ellipsis", @"shuffle"];
        if (redesigned) {
            [controls addObject:SGPreviewIcon(@"info.circle", UIColor.whiteColor, 23)];
            [controls addObject:roundPlay(YES)];
            [controls addObject:SGPreviewIcon(@"person.badge.plus", UIColor.whiteColor, 23)];
        } else {
            for (NSUInteger i = 0; i < icons.count; i++) if (SGPreviewShown(rows, keys[i+1], YES)) {
                UIView *view = SGPreviewIcon(icons[i], UIColor.whiteColor, 22); view.accessibilityIdentifier = keys[i+1]; [controls addObject:view];
            }
            [controls addObject:roundPlay(NO)];
        }
        UIStackView *actions = SGPreviewStack(controls, UILayoutConstraintAxisHorizontal, 13);
        actions.distribution = UIStackViewDistributionEqualSpacing; SGPreviewHeight(actions, 38);
        [info addObject:actions];
        UIStackView *head = SGPreviewStack(@[art, SGPreviewStack(info, UILayoutConstraintAxisVertical, 6)], UILayoutConstraintAxisHorizontal, 12);
        UIView *release = SGPreviewTile(SGL(@"Popular releases"), @"square.stack.fill", nil);
        return SGPreviewStack(@[head, release], UILayoutConstraintAxisVertical, 16);
    }
    NSMutableArray *items = [NSMutableArray array];
    NSString *tabKey = redesigned ? keys[2] : keys[7];
    if (context == 1 && SGPreviewShown(rows, tabKey, !redesigned)) {
        UIStackView *tabs = SGPreviewStack(@[SGPreviewLabel(SGL(@"Music"), 13, UIFontWeightBold, UIColor.whiteColor),
            SGPreviewLabel(SGL(@"Video"), 13, UIFontWeightMedium, SGPreviewSecondary()), SGPreviewLabel(SGL(@"Merch"), 13, UIFontWeightMedium, SGPreviewSecondary())], UILayoutConstraintAxisHorizontal, 8);
        tabs.distribution = UIStackViewDistributionFillEqually; tabs.accessibilityIdentifier = tabKey;
        SGPreviewHeight(tabs, 29); [items addObject:tabs];
    }
    if (redesigned || context == 1) {
        // Release carousels are always present in the redesigned artist list;
        // the sample is illustrative, not an added filter.
        if (redesigned) {
            UIStackView *shelf = SGPreviewStack(@[SGPreviewArt(48, 0, @"music.note"), SGPreviewArt(48, 1, @"moon"), SGPreviewArt(48, 2, @"sun.max")], UILayoutConstraintAxisHorizontal, 8);
            shelf.distribution = UIStackViewDistributionEqualSpacing;
            [items addObject:SGPreviewStack(@[SGPreviewLabel(SGL(@"Popular releases"), 13, UIFontWeightSemibold, UIColor.whiteColor), shelf], UILayoutConstraintAxisVertical, 4)];
        } else {
            [items addObject:SGPreviewTile(SGL(@"Popular releases"), @"square.stack", nil)];
            return SGPreviewStack(items, UILayoutConstraintAxisVertical, 8);
        }
    }
    NSMutableArray *tiles = [NSMutableArray array];
    NSArray *allowed = redesigned ? @[keys[1], keys[3], keys[4], keys[5]] : [keys subarrayWithRange:NSMakeRange(8, keys.count-8)];
    for (SGModRow *row in rows) if ([allowed containsObject:row.key] && SGPreviewShown(rows, row.key, NO))
        [tiles addObject:SGPreviewTile(SGL(row.title), @"square.stack", row.key)];
    for (NSUInteger i=0; i<tiles.count; i+=2) {
        NSArray *pair = i+1<tiles.count ? @[tiles[i], tiles[i+1]] : @[tiles[i], [UIView new]];
        UIStackView *line = SGPreviewStack(pair, UILayoutConstraintAxisHorizontal, 6); line.distribution = UIStackViewDistributionFillEqually; [items addObject:line];
    }
    if (!items.count) [items addObject:SGPreviewLabel(SGL(@"None"), 14, UIFontWeightMedium, SGPreviewSecondary())];
    return SGPreviewStack(items, UILayoutConstraintAxisVertical, 5);
}
