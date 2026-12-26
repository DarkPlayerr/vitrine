// Playlist redesign: no Sort chip in the row over the songs, as the page's header has Sort already.
//
// The row is a Reprise_ActionsBarKit.ActionsBarChipCollectionView, one cell a chip, Sort's with a content view of the
// PlaylistSortToolbar plugin's. Its layout is left alone (a hook on ActionsBarFlowLayout left the row empty): Sort's
// cell is drawn clear and the ones after it are moved into its place. The row is made that much wider than the page,
// past its edge, so those cells are built as they come into view and the scroll ends where the last one does. Right to
// left, the row is left as it is.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Playlist.h"

static const CGFloat kGap = 8;
static char kSortKey;

static BOOL sorts(UIView *cell) {
    for (UIView *content in cell.subviews) {
        if (strstr(class_getName(content.class), "PlaylistSortToolbar")) return YES;
    }
    return NO;
}

static void leaveOutSort(UICollectionView *row) {
    if (!row.window || !row.superview || !SGRPlaylistPageOf(row)) return;
    // Right to left the chips run the other way: Sort stays.
    if (row.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft) return;
    // Where Sort starts and the room it takes with the gap after it, kept while it is out of sight, until the row's
    // chips change.
    NSArray<NSNumber *> *sort = objc_getAssociatedObject(row, &kSortKey);
    if (sort && fabs(sort[2].doubleValue - row.contentSize.width) > 0.5) sort = nil;
    for (UICollectionViewCell *cell in row.visibleCells) {
        if (sorts(cell)) sort = @[@(cell.center.x - cell.bounds.size.width / 2), @(cell.bounds.size.width + kGap), @(row.contentSize.width)];
    }
    objc_setAssociatedObject(row, &kSortKey, sort, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CGFloat from = sort ? sort[0].doubleValue : CGFLOAT_MAX, room = sort ? sort[1].doubleValue : 0;
    for (UICollectionViewCell *cell in row.visibleCells) {
        CGFloat x = cell.center.x - cell.bounds.size.width / 2;
        BOOL itself = sorts(cell);
        CGAffineTransform move = CGAffineTransformMakeTranslation(x > from + 0.5 ? -room : 0, 0);
        if (!CGAffineTransformEqualToTransform(cell.transform, move)) cell.transform = move;
        if (cell.alpha != (itself ? 0 : 1)) cell.alpha = itself ? 0 : 1;
        cell.userInteractionEnabled = !itself;
    }
    CGRect frame = row.frame;
    CGFloat width = row.superview.bounds.size.width + room;
    if (fabs(frame.size.width - width) > 0.5) {
        frame.size.width = width;
        row.frame = frame;
    }
}

%ctor {
    if (!SGRedesignedUI()) return;
    SGRPassView(SGRSwiftClass(@"Reprise_ActionsBarKit", @"ActionsBarChipCollectionView"), ^(UIView *row) { leaveOutSort((UICollectionView *)row); });
}
