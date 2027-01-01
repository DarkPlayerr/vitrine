// Library redesign: the rows of Your Library and of a folder inside it, and the cards of its grid.
//
// Tree (trees/clean/library/03.txt:30-73, 06.txt:28-40): every cell of the list is a
// YourLibrarySwipeableCollectionViewCellContainer holding either a 402x80 row -- id=Playlist.Row.Library,
// Album.Row.Library or Podcast.Row.Library, all three an AutoLayoutStackView {16, 8} 370x64 of
// id=Artwork.Row.Library 64x64 r=4 and, 12pt after it, the title over its kind and its owner -- or a
// 112.67x161.33 card, id=Components.UI.CardLibrary, over id=Components.UI.CardLibrary.Artwork r=4.
//
// Two things are changed, both of them the Music app's library. The artwork takes the Kit's radius for its
// size with continuous corners, Spotify's 4pt being the square corner of its own look; an artist's picture
// already carries a radius half its side and is left the circle it is (r=32 in the trees, 2 of the 90 rows
// recorded). And a hairline runs between the rows from the text's leading edge, which is where a library list
// draws one -- a layer rather than a view, since the rows are reused as fast as the list scrolls, with its
// actions off so a reused row does not slide its line into place.
//
// At the accessibility text sizes a row also gets the height its own text needs (the end of this file).
#import "Core/SGCore.h"
#import "Core/SGSpotifyBuild.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Library.h"

static const CGFloat kRowArtwork = 64, kRowPadding = 8;   // the artwork's side, and the room over and under it
// What a row leaves between its artwork and its text (03.txt:36 and :39: the artwork ends at 64, the text
// starts at 76), and where the hairline starts with it.
static const CGFloat kTextGap = 12;

static char kThumbKey, kCoverKey, kLineKey, kAddRowGlassKey;

// Spotify gives a cover a square corner and an artist's picture a circle. Only the square becomes the Kit's.
static void roundCorners(UIView *artwork, CGFloat radius) {
    if (!artwork) return;
    CGFloat side = MIN(artwork.bounds.size.width, artwork.bounds.size.height);
    CALayer *layer = artwork.layer;
    if (side < 1 || layer.cornerRadius >= side / 2 - 0.5) return;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
    if (!layer.masksToBounds) layer.masksToBounds = YES;
}


static BOOL isLibraryActionRow(UIView *row) {
    NSString *identifier = row.accessibilityIdentifier;
    return [identifier isEqualToString:@"AddArtist.Row.Library"]
        || [identifier isEqualToString:@"AddPodcast.Row.Library"]
        || [identifier isEqualToString:@"AddEvent.Row.Library"]
        || [identifier isEqualToString:@"ImportMusic.Row.Library"];
}

// The action row holding `thumb`, found up from the thumbnail rather than by walking the whole cell: every cell of
// Library asks on every layout.
static UIView *libraryActionRow(UIView *cell, UIView *thumb) {
    for (UIView *v = thumb.superview; v && v != cell.superview; v = v.superview) {
        if (isLibraryActionRow(v)) return v;
    }
    return nil;
}

static UIView *actionFillInThumb(UIView *thumb) {
    for (UIView *child in thumb.subviews.reverseObjectEnumerator) {
        if (![child isMemberOfClass:UIView.class]) continue;
        if (fabs(child.bounds.size.width - thumb.bounds.size.width) > 1
            || fabs(child.bounds.size.height - thumb.bounds.size.height) > 1) continue;
        UIColor *color = child.backgroundColor;
        if (!color && !child.layer.backgroundColor) continue;
        CGFloat alpha = color ? CGColorGetAlpha(color.CGColor) : CGColorGetAlpha(child.layer.backgroundColor);
        if (alpha < 0.05) continue;
        return child;
    }
    return nil;
}

static void glassLibraryAction(UIView *cell, UIView *thumb) {
    UIView *row = thumb ? libraryActionRow(cell, thumb) : nil;
    if (!row) {
        // A cell reused from an action row for an item: its artwork has no glass behind it.
        UIView *left = thumb ? objc_getAssociatedObject(thumb, &kAddRowGlassKey) : nil;
        if (left.superview) [left removeFromSuperview];
        return;
    }
    if (!row.window || fabs(thumb.bounds.size.width - 64) > 2 || fabs(thumb.bounds.size.height - 64) > 2) return;

    UIView *fill = actionFillInThumb(thumb);
    for (UIView *sub in thumb.subviews) {
        if (sub == fill || SGClassEndsWith(sub.class, @"EncoreImageView")) {
            if (sub.backgroundColor) sub.backgroundColor = UIColor.clearColor;
            if (sub.layer.backgroundColor) sub.layer.backgroundColor = NULL;
            if (sub.opaque) sub.opaque = NO;
            if (sub.layer.opaque) sub.layer.opaque = NO;
        }
    }
    if (thumb.opaque) thumb.opaque = NO;
    if (thumb.layer.opaque) thumb.layer.opaque = NO;
    if (fill) SGRHoldClear(fill);

    UIView *glass = SGGlassFor(thumb, &kAddRowGlassKey);
    if (!glass) return;
    if (glass.overrideUserInterfaceStyle != UIUserInterfaceStyleDark) glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    if (!CGRectEqualToRect(glass.frame, thumb.bounds)) glass.frame = thumb.bounds;
    CGFloat radius = thumb.layer.cornerRadius > 0 ? thumb.layer.cornerRadius
                                                  : MIN(thumb.bounds.size.width, thumb.bounds.size.height) / 2;
    SGShapeGlass(glass, radius, NO);
    if (glass.layer.borderWidth > 0) glass.layer.borderWidth = 0;
    SGRGlassSetFilm(glass, YES, radius);
    // Keep the lens at the back of the holder, behind the native glyph.
    // UIKit can reorder subviews during reuse; restore that order on layout.
    if (glass.superview != thumb || thumb.subviews.firstObject != glass)
        [thumb insertSubview:glass atIndex:0];
    if (SGUseLegacyGlass()) SGRUnclipUpTo(thumb, ^BOOL(UIView *v) { return v == cell; });
}

// The line under a row, from its text's leading edge to the trailing edge of the page. A cell holding a card
// has none, and one reused from a row into a card loses the line it was left with.
static void hairline(UIView *cell, UIView *thumb) {
    CALayer *line = objc_getAssociatedObject(cell, &kLineKey);
    CGSize size = cell.bounds.size;
    CGRect artwork = thumb ? SGFrameIn(thumb, cell) : CGRectZero;
    BOOL wanted = thumb && size.width > 300 && size.height <= 240 && artwork.size.width > 1;
    if (!wanted) {
        if (line && !line.hidden) line.hidden = YES;
        return;
    }
    if (!line) {
        line = [CALayer layer];
        line.backgroundColor = SGRHairline().CGColor;
        objc_setAssociatedObject(cell, &kLineKey, line, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (line.superlayer != cell.layer) [cell.layer addSublayer:line];

    CGFloat thickness = 1.0 / MAX(1, cell.window.screen.scale ?: UIScreen.mainScreen.scale);
    BOOL rtl = cell.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat start = rtl ? 0 : CGRectGetMaxX(artwork) + kTextGap, end = rtl ? CGRectGetMinX(artwork) - kTextGap : size.width;
    CGRect frame = CGRectMake(start, size.height - thickness, MAX(0, end - start), thickness);
    if (line.hidden || !CGRectEqualToRect(line.frame, frame)) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        line.hidden = NO;
        line.frame = frame;
        [CATransaction commit];
    }
}

static void style(UIView *cell) {
    UIView *thumb = SGRFindByIdentifier(cell, @"Artwork.Row.Library", &kThumbKey);
    if (thumb) roundCorners(thumb, SGRRadiusThumb);
    else roundCorners(SGRFindByIdentifier(cell, @"Components.UI.CardLibrary.Artwork", &kCoverKey), SGRRadiusCover);
    hairline(cell, thumb);
    glassLibraryAction(cell, thumb);

    // The first cell that held an artwork, so the line says what was found rather than what had not loaded yet.
    static BOOL logged;
    if (!logged && thumb && thumb.bounds.size.width > 1) {
        logged = YES;
        SGLog(@"redesign library: rows styled, first cell %@, thumbnail %@ at r=%.1f",
              NSStringFromCGSize(cell.bounds.size), NSStringFromCGSize(thumb.bounds.size), thumb.layer.cornerRadius);
    }
}

%hook _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer
- (void)layoutSubviews {
    %orig;
    style((UIView *)self);
    // A new row's artwork is not laid out in the cell's first pass, and the rows first shown get no other: they had no line.
    static char kSecondKey;
    if (objc_getAssociatedObject(self, &kSecondKey)) return;
    objc_setAssociatedObject(self, &kSecondKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakSelf = (UIView *)self;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *cell = weakSelf;
        if (cell) style(cell);
    });
}
%end

#pragma mark - a row's height at the accessibility text sizes

// Spotify gives every row of the list one fixed height for each text size, whatever the row holds (9.2.10: 80pt, 88 from
// XXL, then the heights below), which left a 64pt cover and two lines of 72 in 162pt of black. The list's section is made
// with Spotify's own cells fitted to their text instead (they fit themselves when a layout asks): the height asked for is
// turned into an estimate, that of a title and a subtitle of a line each, as most rows are. So a row is never lower than
// that nor higher than Spotify's. A folder and Library's search lay their rows out in layouts of their own and keep
// Spotify's height.
static CGFloat spotifyRowHeight(void) {
    UIContentSizeCategory size = UIApplication.sharedApplication.preferredContentSizeCategory;
    if (!UIContentSizeCategoryIsAccessibilityCategory(size)) return 0;
    if ([size isEqualToString:UIContentSizeCategoryAccessibilityMedium]) return 150;
    if ([size isEqualToString:UIContentSizeCategoryAccessibilityLarge]) return 162;
    if ([size isEqualToString:UIContentSizeCategoryAccessibilityExtraLarge]) return 174;
    if ([size isEqualToString:UIContentSizeCategoryAccessibilityExtraExtraLarge]) return 186;
    return 210;
}

// Spotify's two lines are as large as these two styles (17 and 13pt at the default size).
static CGFloat fittedRowHeight(void) {
    CGFloat text = SGRFont(UIFontTextStyleBody, UIFontWeightRegular, nil).lineHeight
        + SGRFont(UIFontTextStyleFootnote, UIFontWeightRegular, nil).lineHeight;
    return MAX(kRowArtwork, ceil(text)) + 2 * kRowPadding;
}

// The height to look for while Spotify makes a section, 0 the rest of the time, and whether it was asked for.
static CGFloat sg_fixedRow;
static BOOL sg_rowFitted;

%group FittedRows
%hook _TtC28YourLibrary_YourLibraryXImpl30YourLibraryCompositionalLayout
- (id)initWithSectionProvider:(UICollectionViewCompositionalLayoutSectionProvider)provider configuration:(id)configuration {
    return %orig(^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> environment) {
        CGFloat fixed = spotifyRowHeight();
        if (fixed <= 0) return provider(section, environment);
        sg_fixedRow = fixed;
        sg_rowFitted = NO;
        NSCollectionLayoutSection *made = provider(section, environment);
        sg_fixedRow = 0;
        // Only the list's rows stand without a gap. The grid's cards and the pins can happen to be as high.
        if (sg_rowFitted && made.interGroupSpacing > 0) made = provider(section, environment);
        return made;
    }, configuration);
}
%end

%hook NSCollectionLayoutDimension
+ (instancetype)absoluteDimension:(CGFloat)dimension {
    if (sg_fixedRow <= 0 || dimension != sg_fixedRow) return %orig;
    sg_rowFitted = YES;
    return [self estimatedDimension:fittedRowHeight()];
}
%end

%hook _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attributes {
    CGFloat highest = spotifyRowHeight();
    if (highest <= 0) return %orig;
    CGSize asked = attributes.size;
    UICollectionViewLayoutAttributes *fitted = %orig;
    BOOL row = asked.width > 300 && SGRFindByIdentifier((UIView *)self, @"Artwork.Row.Library", &kThumbKey);
    // A cell with nothing in it yet fits itself to nothing, and the list would then make every one of its cells at once.
    if (!row && fitted.size.height >= 1) return fitted;
    CGFloat height = row ? MIN(highest, MAX(fittedRowHeight(), ceil(fitted.size.height))) : MAX(1, asked.height);
    CGSize size = CGSizeMake(asked.width, height);
    if (!CGSizeEqualToSize(fitted.size, size)) fitted.size = size;
    return fitted;
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    // The heights and the cells that fit themselves were read in 9.2.10.
    if (SGSpotifyUses92Architecture()) {
        %init(FittedRows);
    }
    SGRequireClasses(@[@"_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer"]);
}
