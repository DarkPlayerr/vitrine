// Redesign, iOS 26 and later: a genre's page and Live Events go to black under their bar, as a playlist's, an album's and an
// artist's page go to their color there (Kit/SGRBarTitle.h). Covers ran on behind the name, which could not be read over them.
//
// Trees (9.2.10, 2027-01-01). Both headers stand over the list, and get lower with the finger until they are the bar alone,
// 54 pt under the status bar (118 and 116 of a 62 pt one), the large title gone and the small one in:
//   Browse_GenrePageImpl.HeaderView                          168 to 116
//   LiveEventsPageHeaderView > LegacyUI_ECMCoreKit.HeaderLayout  178 to 118, and under it the filter chips, to 156
// The shade follows that height and nothing else. It is the first view in the header, so Spotify's own tint, the name and the
// chips stay over it. The header's height is set on every step of the scroll, which lays it out.
//
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"

// The bar under the status bar; how much higher than it the header is as the shade begins, and over how much it comes in.
static const CGFloat kBar = 54, kBegins = 36, kOver = 28;
// How far under what it is behind the shade is clear.
static const CGFloat kUnder = 34;

static char kShadeKey, kLayoutKey;

@interface SGRHeaderShade : UIView
@end
@implementation SGRHeaderShade
+ (Class)layerClass { return CAGradientLayer.class; }
@end

// `height` is the part of `header` that gets lower, `foot` where the solid part ends.
static void shade(UIView *header, CGFloat height, CGFloat foot) {
    if (!header.window || header.bounds.size.width < 1 || foot < 1) return;
    SGRHeaderShade *view = objc_getAssociatedObject(header, &kShadeKey);
    if (!view) {
        view = [SGRHeaderShade new];
        view.userInteractionEnabled = NO;
        view.alpha = 0;
        ((CAGradientLayer *)view.layer).colors = @[(id)UIColor.blackColor.CGColor, (id)UIColor.blackColor.CGColor,
                                                   (id)[UIColor.blackColor colorWithAlphaComponent:0].CGColor];
        objc_setAssociatedObject(header, &kShadeKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (header.subviews.firstObject != view) [header insertSubview:view atIndex:0];
    CGRect frame = CGRectMake(0, 0, header.bounds.size.width, foot + kUnder);
    if (!CGRectEqualToRect(view.frame, frame)) {
        [UIView performWithoutAnimation:^{ view.frame = frame; }];
        ((CAGradientLayer *)view.layer).locations = @[@0, @(foot / (foot + kUnder)), @1];
    }
    CGFloat least = header.window.safeAreaInsets.top + kBar;
    CGFloat alpha = MAX(0, MIN(1, (least + kBegins - height) / kOver));
    if (fabs(view.alpha - alpha) > 0.01 || (view.alpha != alpha && (alpha == 0 || alpha == 1))) view.alpha = alpha;
}

%ctor {
    if (!SGRedesignedUI() || SGBelowiOS26()) return;
    SGRPassView(SGRSwiftClass(@"Browse_GenrePageImpl", @"HeaderView"), ^(UIView *header) {
        // The buttons end 10 pt over the bar's foot.
        shade(header, header.bounds.size.height, header.window.safeAreaInsets.top + SGRGlassCircleSize);
    });
    SGRPassView(SGRSwiftClass(@"LiveEvents_LiveEventsPageImpl", @"LiveEventsPageHeaderView"), ^(UIView *header) {
        UIView *layout = SGFindRemembered(header, &kLayoutKey, ^BOOL(UIView *v) { return SGClassEndsWith(v.class, @"HeaderLayout"); });
        // The chips end 12 pt over the header's foot.
        if (layout) shade(header, layout.bounds.size.height, header.bounds.size.height - 12);
    });
}
