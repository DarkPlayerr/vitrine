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
static char kCoverKey, kLookKey;
static Class sListClass;

// NO when the cell has no cover of that side, or none sized yet. `other` says whether it has a picture of another shape,
// an episode's, and so is laid out and will get no cover.
static BOOL roundCover(UIView *cell, CGFloat side, CGFloat radius, BOOL *other) {
    __block BOOL seen = NO;
    UIView *cover = SGFindRemembered(cell, &kCoverKey, ^BOOL(UIView *v) {
        if (!v.clipsToBounds) return NO;
        CGSize size = v.bounds.size;
        if (fabs(size.height - side) >= 0.5) return NO;
        if (fabs(size.width - side) < 0.5) return YES;
        if (size.width > side && size.width <= 2 * side) seen = YES;
        return NO;
    });
    if (other) *other = seen;
    if (!cover) return NO;
    if (!CGAffineTransformIsIdentity(cover.transform)) return YES;   // the first result's, drawn large
    CALayer *layer = cover.layer;
    if (layer.cornerRadius >= side / 2 - 0.5) return YES;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
    return YES;
}

// A cell in which no cover was found, a heading's or an episode's (its picture is wider) or one not laid out yet: looked at
// again a few times, one look at a time, then left alone. A layout pass looks only when the cell has another size or was
// reused, since these passes come while the list scrolls.
@interface SGRCoverLook : NSObject
@property (nonatomic) CGSize size;
@end
@implementation SGRCoverLook
@end

static void lookAgain(UIView *cell, SGRCoverLook *look, NSUInteger times, CGFloat side, CGFloat radius) {
    NSArray<NSNumber *> *waits = SGRSettleDelays;
    if (times >= waits.count) return;
    double wait = waits[times].doubleValue - (times ? waits[times - 1].doubleValue : 0);
    __weak UIView *weakCell = cell;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIView *strongCell = weakCell;
        if (!strongCell || objc_getAssociatedObject(strongCell, &kLookKey) != look) return;
        // Off screen, or a cover: the next layout pass looks for itself.
        if (!strongCell.window || roundCover(strongCell, side, radius, NULL)) objc_setAssociatedObject(strongCell, &kLookKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        else lookAgain(strongCell, look, times + 1, side, radius);
    });
}

%hook SGRSearchCoverCell
- (void)layoutSubviews {
    %orig;
    UICollectionViewCell *cell = (UICollectionViewCell *)self;
    // Every Element list of the app has this cell.
    BOOL card = SGClassNamed(object_getClass(cell.contentView), @"RecommendationsCardElement");
    if (!card && ![cell.superview isKindOfClass:sListClass]) return;
    CGFloat side = card ? cell.bounds.size.width : kRowCover, radius = card ? SGRRadiusCover : SGRRadiusThumb;
    SGRCoverLook *look = objc_getAssociatedObject(cell, &kLookKey);
    if (look && CGSizeEqualToSize(look.size, cell.bounds.size)) return;
    BOOL other = NO, found = roundCover(cell, side, radius, &other);
    if (found && !look) return;
    look = found ? nil : [SGRCoverLook new];
    look.size = cell.bounds.size;
    objc_setAssociatedObject(cell, &kLookKey, look, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // An album's row is sized after the cell's first pass, and the cell is laid out no more.
    if (look && !other) lookAgain(cell, look, 0, side, radius);
}

- (void)prepareForReuse {
    %orig;
    if (objc_getAssociatedObject(self, &kLookKey)) objc_setAssociatedObject(self, &kLookKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    Class cell = SGRSwiftClass(@"Element_List", @"CollectionViewCell");
    sListClass = SGRSwiftClass(@"Search_FeatureImpl", @"TouchCancellingCollectionView");
    if (cell && sListClass) %init(SGRSearchCoverCell = cell);
    else SGLog(@"class Element_List CollectionViewCell or Search's list not found, the covers of Search keep Spotify's corners");
}
