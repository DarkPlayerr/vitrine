// The section headings of Search's results ("Jump in: ...", "More results") at the size of every other page's, 22 and bold.
// Spotify's are its 20pt title font (9.1.90, 9.2.10):
//
//   Element_List.CollectionViewCell 402x31 > ... > UIView id=Components.UI.SectionHeadingSearch > UIView
//     > AutoLayoutStackView {16, 4} 370x23 > UIView > SPTEncoreLabel > UILabel
//
// The cell has room for the larger letters, so it is Spotify's own label that takes the font, about the middle it has.
//
// The bar under a song that is on more than one release ("More releases") starts at the page's margin here, with the covers
// under it. Spotify pins its stack 8 pt from both edges of the cell, by two constraints.
//
// A song's row has its ⋯ before its check; an album's and an artist's rows have the ⋯ at the edge and the check inside it.
// Here it goes their way: the ⋯ to where an album's row has it, the check as far before it as Spotify had it after. A row
// with a plus alone (an album, a playlist) keeps it. Spotify's tree (9.2.10, 2027-01-01), at the end of the row:
//
//   UIView 90x48 > UIView {0, 0} 40x48 > EncoreButton 48x48 id=Components.UI.ContextMenuButton (the system menu's button in it)
//                > UIView {40, 0} 50x48 id=Components.TrackRowSearch.SaveButton > UIButton id=Components.UI.AddToButton
//
// The two views in it are moved by a transform, which a layout leaves alone, after each layout of the view that holds
// them. The ⋯ is wider than what holds it and the check ends up partly outside the 90 pt, so the row's content hands the
// touches there to them. The large first result places its own buttons (SearchTopCard.x).
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Core/SGSpotifyBuild.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Search.h"

%hook SPTEncoreLabel
- (void)layoutSubviews {
    %orig;
    UIView *label = (UIView *)self, *line = label.superview;
    if (![line.superview.superview.superview.accessibilityIdentifier isEqualToString:@"Components.UI.SectionHeadingSearch"]) return;
    UILabel *text = (UILabel *)label.subviews.firstObject;
    if (![text isKindOfClass:UILabel.class] || label.bounds.size.width < 1) return;
    UIFont *font = SGRFont(UIFontTextStyleTitle2, UIFontWeightBold, UIContentSizeCategoryExtraExtraExtraLarge);
    if (![text.font isEqual:font]) text.font = font;
    CGSize size = [text sizeThatFits:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)];
    BOOL rtl = SGRRightToLeft(label);
    CGFloat width = MIN(ceil(size.width), rtl ? CGRectGetMaxX(label.frame) : line.bounds.size.width - label.frame.origin.x);
    CGRect frame = CGRectMake(rtl ? label.bounds.size.width - width : 0, (label.bounds.size.height - ceil(size.height)) / 2, width, ceil(size.height));
    if (!CGRectEqualToRect(text.frame, frame)) text.frame = frame;
}
%end

static void insetVersions(UIView *background) {
    UIView *bar = background.superview;
    for (NSLayoutConstraint *edge in bar.superview.constraints) {
        if (edge.firstItem != bar || (edge.firstAttribute != NSLayoutAttributeLeading && edge.firstAttribute != NSLayoutAttributeTrailing)) continue;
        CGFloat constant = copysign(SGRSideMargin, edge.constant);
        if (edge.constant != 0 && edge.constant != constant) edge.constant = constant;
    }
}

#pragma mark - a song's buttons

// From the middle of an album row's ⋯ to the row's end.
static const CGFloat kMoreToEnd = 32;
// How far the ⋯ takes touches towards the check, and how wide the check's room before that is.
static const CGFloat kMoreReach = 22, kSaveReach = 44;

static char kSaveKey, kMoreKey, kReachKey;

static void slide(UIView *view, CGFloat x) {
    CGAffineTransform to = CGAffineTransformMakeTranslation(x, 0);
    if (!CGAffineTransformEqualToTransform(view.transform, to)) view.transform = to;
}

// `holder` holds the ⋯ beside `save`, and is moved only while the two have changed places.
static void reachButtons(UIView *content, UIView *holder, UIView *more, UIView *save) {
    if (objc_getAssociatedObject(content, &kReachKey)) return;
    objc_setAssociatedObject(content, &kReachKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakContent = content;
    __weak UIView *weakHolder = holder;
    __weak UIView *weakMore = more;
    __weak UIView *weakSave = save;
    SGRFilterHitTest(content, ^UIView *(UIView *hit, CGPoint point) {
        UIView *row = weakContent, *dots = weakMore, *check = weakSave;
        if (!dots || !check || weakHolder.transform.tx == 0 || !SGIsInside(dots, row) || !SGIsInside(check, row)) return hit;
        if (!row.userInteractionEnabled || !CGRectContainsPoint(row.bounds, point)) return hit;
        CGFloat middle = [dots convertPoint:CGPointMake(CGRectGetMidX(dots.bounds), 0) toView:row].x;
        CGFloat after = SGRRightToLeft(row) ? middle - point.x : point.x - middle;
        if (after > dots.bounds.size.width / 2 || after < -kMoreReach - kSaveReach) return hit;
        UIView *button = after >= -kMoreReach ? dots : check;
        return [button hitTest:[row convertPoint:point toView:button] withEvent:nil] ?: hit;
    });
}

static void orderButtons(UIView *cell) {
    UIView *save = SGRFindByIdentifier(cell, @"Components.TrackRowSearch.SaveButton", &kSaveKey), *both = save.superview;
    UIView *more = both ? SGRFindByIdentifier(both, @"Components.UI.ContextMenuButton*", &kMoreKey) : nil, *holder = more;
    while (holder && holder.superview != both) holder = holder.superview;
    if (!holder || holder == save) return;
    // Its stacks size what is in them after the cell's pass.
    SGRWatchLayout(both, ^(UIView *view) {
        UIView *up = view.superview;
        while (up && ![up isKindOfClass:UICollectionViewCell.class]) up = up.superview;
        if (up) orderButtons(up);
    });
    if (SGRSearchHasTopCard(cell)) {
        // The card moves both together, and the check by what holds it.
        slide(holder, 0);
        return;
    }
    BOOL rtl = SGRRightToLeft(both);
    CGFloat forward = rtl ? -1 : 1, wide = save.bounds.size.width;
    // Where Spotify laid them: a transform moves no center.
    CGFloat dots = holder.center.x - holder.bounds.size.width / 2 + [more convertPoint:CGPointMake(CGRectGetMidX(more.bounds), 0) toView:holder].x;
    CGFloat check = save.center.x, apart = (check - dots) * forward;
    if (save.hidden || holder.hidden || wide < 1 || more.bounds.size.width < 1 || apart <= 0 || fabs(save.center.y - holder.center.y) > 1) {
        slide(holder, 0);
        slide(save, 0);
        return;
    }
    CGFloat to = check + forward * (wide / 2 - kMoreToEnd);
    slide(holder, to - dots);
    slide(save, to - forward * apart - check);
    // The row's own content, the first plain view that is wider than the two.
    UIView *content = both.superview;
    while (content && content != cell && !([content isMemberOfClass:UIView.class] && content.bounds.size.width > both.bounds.size.width + kSaveReach)) content = content.superview;
    if (content && content != cell) reachButtons(content, holder, more, save);
}

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    Class list = SGRSwiftClass(@"Search_FeatureImpl", @"TouchCancellingCollectionView");
    // Seen on 9.2.10 and iOS 26 only, so anything older keeps Spotify's order.
    if (list && SGSpotifyUses92Architecture() && !SGBelowiOS26()) {
        SGRPassView(SGRSwiftClass(@"Element_List", @"CollectionViewCell"), ^(UIView *v) {
            if (v.window && [v.superview isKindOfClass:list] && !SGRSearchIsSuggestionRow((UICollectionViewCell *)v)) orderButtons(v);
        });
    }
    SGRPassView(NSClassFromString(@"_TtC18Search_FeatureImplP33_C487A23DE67BE7155768DE3A0EC24AA927TrackVersionsBackgroundView"), ^(UIView *v) { insetVersions(v); });
}
