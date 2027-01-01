// Artist redesign, iOS 26 and later: the chips over Popular Releases (All, Albums, Singles...) as the genres over Liked
// Songs are: a flat white 10%, or Liquid Glass with Glass playlist chips on (Playlist/PlaylistChipsGlass.x, read at launch).
//
// Tree (9.2.10): Creator.PopularReleases.FilterChips, a NestedChipsView of Encore ChipViews. Liked Songs' chips are
// NestedChipViews filled by their PillView, which PlaylistChipsGlass.x dresses on a playlist's page alone. These are in
// NestedChipProviderContainerViews, their PillView is clear until the chip is picked, and a Reprise_LiquidGlassKit
// FrostedChipView under it draws a flat blur. So only what that view draws is swapped, as for the search filters
// (Search/SearchFilterGlass.x): the picked chip's solid pill lies over the whole of it. The chips keep Spotify's widths.
//
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Core/SGGlass.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Artist.h"

static char kOursKey;
static BOOL sGlass;

// Encore's chips are on many screens: asked once of each view, and kept on it.
static BOOL onArtistPage(UIView *frost) {
    NSNumber *known = objc_getAssociatedObject(frost, &kOursKey);
    if (known) return known.boolValue;
    if (!frost.window) return NO;
    BOOL ours = SGClassIs(frost.superview.class, @"_TtCE15Encore_ChipsKitO16EncoreFoundation6Encore8ChipView") && SGRArtistPageOf(frost);
    objc_setAssociatedObject(frost, &kOursKey, @(ours), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return ours;
}

static void dressChip(UIVisualEffectView *frost) {
    if (!onArtistPage(frost) || frost.bounds.size.height < 1) return;
    static Class glass;
    static UIColor *flat;   // what Spotify paints Liked Songs' chips
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        glass = NSClassFromString(@"UIGlassEffect");
        flat = [UIColor colorWithWhite:1 alpha:0.10];
    });
    BOOL onGlass = sGlass && !SGRReduceTransparency();
    UIColor *fill = onGlass ? nil : sGlass ? SGRSolidGlassFill() : flat;
    if (onGlass ? [frost.effect isKindOfClass:glass] : !frost.effect && [frost.contentView.backgroundColor isEqual:fill]) return;
    [UIView performWithoutAnimation:^{
        frost.contentView.backgroundColor = fill;
        if (!onGlass) {
            frost.effect = nil;
            return;
        }
        frost.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        frost.effect = SGGlassEffect();
        SGShapeGlass(frost, frost.bounds.size.height / 2, YES);
    }];
}

%ctor {
    if (!SGRedesignedUI() || SGBelowiOS26()) return;
    sGlass = SGHidden(SGRKeyPlaylistGlassChips);
    Class frost = NSClassFromString(@"_TtCO22Reprise_LiquidGlassKit11LiquidGlass15FrostedChipView");
    if ([frost isSubclassOfClass:UIVisualEffectView.class]) SGRPassView(frost, ^(UIView *v) { dressChip((UIVisualEffectView *)v); });
    else SGLog(@"class Reprise_LiquidGlassKit FrostedChipView not found, the artist's chips keep Spotify's look");
}
