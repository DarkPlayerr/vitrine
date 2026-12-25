// Search's covers at the redesign's corners, continuous: a row's thumbnail at SGRRadiusThumb on the recents, the page
// typed into and the results page, and a card of the results page's carousels ("Jump in: ...") at SGRRadiusCover, as
// Home's cards are. Spotify cuts them unevenly: a song's, an album's and a card's square, a playlist's and a recent's by
// 4 pt. An artist's circle is left alone.
//
// Tree (9.2.10): every row of those lists (Search_FeatureImpl.TouchCancellingCollectionView) keeps its cover as a
// clipping 48x48 view: a Search_ECMKit.MaskView in a song's, an artist's and a recent's row (r=0, 24 and 4), a plain
// UIView in an album's (r=0) and a playlist's (r=4). SearchTopCard.x may scale the first result's up and round it for
// that size, so a scaled one is left alone. A carousel is a list of its own in one of the results' cells, and each of its cells
// (RecommendationsCardElement) holds a clipping square as wide as itself, 113 pt.
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"

static const CGFloat kRowCover = 48;
static char kCoverKey;
static Class sListClass;

// NO when the cell has no cover of that side, or none sized yet.
static BOOL roundCover(UIView *cell, CGFloat side, CGFloat radius) {
    UIView *cover = SGFindRemembered(cell, &kCoverKey, ^BOOL(UIView *v) {
        return v.clipsToBounds && fabs(v.bounds.size.width - side) < 0.5 && fabs(v.bounds.size.height - side) < 0.5;
    });
    if (!cover) return NO;
    if (!CGAffineTransformIsIdentity(cover.transform)) return YES;   // the first result's, drawn large
    CALayer *layer = cover.layer;
    if (layer.cornerRadius >= side / 2 - 0.5) return YES;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
    return YES;
}

%hook SGRSearchCoverCell
- (void)layoutSubviews {
    %orig;
    UICollectionViewCell *cell = (UICollectionViewCell *)self;
    // Every Element list of the app has this cell.
    BOOL card = SGClassNamed(object_getClass(cell.contentView), @"RecommendationsCardElement");
    if (!card && ![cell.superview isKindOfClass:sListClass]) return;
    CGFloat side = card ? cell.bounds.size.width : kRowCover, radius = card ? SGRRadiusCover : SGRRadiusThumb;
    if (roundCover(cell, side, radius)) return;
    // An album's row is sized after the cell's first pass, and the cell is laid out no more.
    SGRRepeatViewPass(cell, SGRSettleDelays, ^(UIView *view) { roundCover(view, side, radius); });
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    Class cell = SGRSwiftClass(@"Element_List", @"CollectionViewCell");
    sListClass = SGRSwiftClass(@"Search_FeatureImpl", @"TouchCancellingCollectionView");
    if (cell && sListClass) %init(SGRSearchCoverCell = cell);
    else SGLog(@"class Element_List CollectionViewCell or Search's list not found, the covers of Search keep Spotify's corners");
}
