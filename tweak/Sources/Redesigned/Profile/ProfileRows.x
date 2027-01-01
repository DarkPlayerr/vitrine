// A person's playlists on their profile, iOS 26 and later, as rows of every other page's: the ⋯ where an album's or a
// playlist's row has it, a hairline between two rows, and the cover's corners.
//
// Tree (9.2.10, 2027-01-01): a table's Profile_PlatformComponentsImpl PlaylistElementCell 402x64 > ... > Encore ListRow
//   > ... > StackView {16, 8} 370x48 > ImageView 48x48, a stack of two labels, and Button.Tertiary {322, 0} 48x48, the ⋯,
// whose dots end up 40 pt from the row's end where the others' are 32.
//
// The ⋯ moves by a transform, which a layout leaves alone. It then ends outside the stack that holds it, so the row hands it
// the touches there.
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"

// From the middle of a row's ⋯ to the row's end.
static const CGFloat kMoreToEnd = 32;

static char kMoreKey, kTitleKey, kCoverKey, kLineKey, kReachKey;

static void placeMore(UIView *row) {
    UIView *more = SGRFindByIdentifier(row, @"Encore.Button.Tertiary", &kMoreKey);
    if (more.bounds.size.width < 1) return;
    BOOL rtl = SGRRightToLeft(row);
    // Where Spotify laid it: a transform moves no center.
    CGFloat middle = [more.superview convertPoint:more.center toView:row].x;
    CGFloat wanted = rtl ? kMoreToEnd : row.bounds.size.width - kMoreToEnd;
    CGAffineTransform move = CGAffineTransformMakeTranslation(wanted - middle, 0);
    if (!CGAffineTransformEqualToTransform(more.transform, move)) more.transform = move;
    if (objc_getAssociatedObject(row, &kReachKey)) return;
    objc_setAssociatedObject(row, &kReachKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakRow = row;
    __weak UIView *weakMore = more;
    SGRFilterHitTest(row, ^UIView *(UIView *hit, CGPoint point) {
        UIView *strongRow = weakRow, *dots = weakMore;
        if (!dots || !SGIsInside(dots, strongRow) || !strongRow.userInteractionEnabled) return hit;
        return [dots hitTest:[strongRow convertPoint:point toView:dots] withEvent:nil] ?: hit;
    });
}

static BOOL isLast(UITableViewCell *cell) {
    UIView *up = cell.superview;
    while (up && ![up isKindOfClass:UITableView.class]) up = up.superview;
    UITableView *table = (UITableView *)up;
    NSIndexPath *path = [table indexPathForCell:cell];
    return !path || path.row + 1 >= [table numberOfRowsInSection:path.section];
}

static void dress(UITableViewCell *cell) {
    if (!cell.window) return;
    [cell.contentView layoutIfNeeded];   // a new row has no size in its views before it
    UIView *row = SGRListRowIn(cell);
    if (row.bounds.size.width < 1) return;
    placeMore(row);
    UIView *cover = SGRFindByIdentifier(row, @"Encore.ImageView", &kCoverKey);
    if (cover && cover.layer.cornerRadius != SGRRadiusThumb) {
        cover.layer.cornerRadius = SGRRadiusThumb;
        cover.layer.cornerCurve = kCACornerCurveContinuous;
        cover.clipsToBounds = YES;
    }
    UIView *title = SGRFindByIdentifier(row, @"Encore.Label", &kTitleKey);
    if (title.bounds.size.width < 1) return;
    CGRect text = [title convertRect:title.bounds toView:row];
    BOOL rtl = SGRRightToLeft(row);
    CGFloat leading = rtl ? row.bounds.size.width - CGRectGetMaxX(text) : CGRectGetMinX(text);
    SGRLayoutHairline(row, &kLineKey, rtl ? SGRSideMargin : leading, isLast(cell) ? 0 : MAX(0, row.bounds.size.width - leading - SGRSideMargin));
}

%ctor {
    if (!SGRedesignedUI() || SGBelowiOS26()) return;
    SGRPassView(SGRPrivateSwiftClass(@"Profile_PlatformComponentsImpl", @"PlaylistElementCell"), ^(UIView *cell) {
        if ([cell isKindOfClass:UITableViewCell.class]) dress((UITableViewCell *)cell);
    });
}
