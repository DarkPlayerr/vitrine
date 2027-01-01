// SongDNA redesign: the contributor's pop-up on glass. Tapping a contributor on the map opens a card over it
// (SongDNA_MapKit.DNAPopupView): a #1F1F1F rounded card, r=16, holding the contributor's name with a chevron at its
// trailing edge, a two-line story, and the "View 81 songs together" button (an Encore Secondary,
// id=dna-blend-button-cta).
//
// The card's grey goes and a glass pane of the sheets' body (SGRThickenSheetGlass, as the redesign's dialogs have)
// stands behind its content; the chevron gets a glass circle of its own behind it, and the button is made a glass
// capsule. Nothing of Spotify's is replaced, so the name still opens the contributor and the button still plays the
// blend.
//
// From iOS 26 the pane is the system's glass as it comes, and the only glass: a circle or a capsule on it would be glass on
// glass.
//
// The card is laid out and painted after it is attached, so the pass runs from its layout and again a moment later.
// The little arrow (SongDNA_MapKit.ArrowView) that points from the card at the contributor is left as Spotify draws it
// below iOS 26.
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Pages/Pages.h"

static const CGFloat kPopupRadius = 16, kChevronSide = 28;

static char kPaneKey, kChevronKey, kButtonKey;

// The card's own paint: its one subview that is the opaque grey, as wide as the card. Once dressed its grey is
// clear, so it is then the subview that holds our pane. Looking for the grey alone found no card from the second
// pass on, and the first one runs before the heading and the button are laid out (the chevron 0pt wide), so the
// chevron and the button never got their glass.
static UIView *cardOf(UIView *popup) {
    for (UIView *sub in popup.subviews) {
        if (objc_getAssociatedObject(sub, &kPaneKey) || SGRIsSheetSurface(sub.layer.backgroundColor)) return sub;
    }
    return nil;
}

// From iOS 26 the card and the arrow that points from it at the contributor are one piece of glass: two shapes in a glass
// container, which melts shapes that touch into one, the arrow a square on its corner with its middle on the card's edge. The
// container is the popup's and not the card's, which clips. Spotify's own arrow is a dark shape beside the popup: it loses its
// fill and keeps its place, which says where the glass one goes.
static const CGFloat kTipSide = 16, kTipRadius = 3, kTipSpacing = 12;
static char kTipKey, kBodyKey, kOutKey;

static UIView *glassPart(UIView *host, const void *key, CGFloat radius) {
    UIView *part = objc_getAssociatedObject(host, key);
    if (part) return part;
    part = [[UIVisualEffectView alloc] initWithEffect:SGGlassEffect()];
    SGShapeGlass(part, radius, NO);
    objc_setAssociatedObject(host, key, part, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return part;
}

static UIView *arrowOf(UIView *popup) {
    for (UIView *view in popup.superview.subviews) if (SGClassEndsWith(view.class, @"ArrowView")) return view;
    return nil;
}

// Whether a view or one it stands in is still drawn faded.
static BOOL fading(UIView *popup) {
    for (UIView *view = popup; view; view = view.superview) {
        CALayer *shown = view.layer.presentationLayer ?: view.layer;
        if (shown.opacity < 0.999) return YES;
    }
    return NO;
}

static void dressPopup(UIView *popup);

// While the card fades the system draws the two shapes apart, a diamond on the card: the arrow waits inside, unseen, and grows
// out of the edge once the card stands. Looked at every 50 ms, for 1.5 s at most.
static void letArrowOut(UIView *popup, NSUInteger tries) {
    __weak UIView *weak = popup;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        UIView *still = weak;
        if (!still.window || objc_getAssociatedObject(still, &kOutKey)) return;
        if (fading(still) && tries < 30) {
            letArrowOut(still, tries + 1);
            return;
        }
        if (still.alpha < 1) return;
        dressPopup(still);   // the arrow inside, shown there without a movement
        objc_setAssociatedObject(still, &kOutKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (SGRReduceMotion()) dressPopup(still);
        else [UIView animateWithDuration:0.25 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0
                                 options:UIViewAnimationOptionAllowUserInteraction animations:^{ dressPopup(still); } completion:nil];
    });
}

static void keepArrowIn(UIView *popup) {
    objc_setAssociatedObject(popup, &kOutKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    dressPopup(popup);
}

static void systemPane(UIView *popup, UIView *card) {
    UIVisualEffectView *pane = objc_getAssociatedObject(card, &kPaneKey);
    if (!pane) {
        Class container = NSClassFromString(@"UIGlassContainerEffect");
        UIVisualEffect *merging = container ? [container new] : nil;
        // Shapes nearer than this run into each other; at 0 the two are drawn one over the other, a diamond on the card.
        if ([merging respondsToSelector:NSSelectorFromString(@"setSpacing:")]) [merging setValue:@(kTipSpacing) forKey:@"spacing"];
        pane = [[UIVisualEffectView alloc] initWithEffect:merging];
        pane.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        pane.userInteractionEnabled = NO;
        pane.accessibilityElementsHidden = YES;
        objc_setAssociatedObject(card, &kPaneKey, pane, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (popup.subviews.firstObject != pane) [popup insertSubview:pane atIndex:0];
    UIView *arrow = arrowOf(popup);
    for (CALayer *layer in arrow.layer.sublayers) {
        if ([layer isKindOfClass:CAShapeLayer.class] && ((CAShapeLayer *)layer).fillColor) ((CAShapeLayer *)layer).fillColor = NULL;
    }
    CGRect body = [card convertRect:card.bounds toView:popup];
    CGPoint tip = [popup convertPoint:arrow.center fromView:arrow.superview];
    tip.y = tip.y < CGRectGetMidY(body) ? CGRectGetMinY(body) : CGRectGetMaxY(body);
    CGRect frame = CGRectInset(body, -kTipSide, -kTipSide);
    if (!CGRectEqualToRect(pane.frame, frame)) pane.frame = frame;
    UIView *bodyGlass = glassPart(pane, &kBodyKey, kPopupRadius);
    if (bodyGlass.superview != pane.contentView) [pane.contentView addSubview:bodyGlass];
    CGRect inside = CGRectOffset(body, -frame.origin.x, -frame.origin.y);
    if (!CGRectEqualToRect(bodyGlass.frame, inside)) bodyGlass.frame = inside;
    UIView *tipGlass = glassPart(pane, &kTipKey, kTipRadius);
    if (tipGlass.superview != pane.contentView) {
        tipGlass.bounds = CGRectMake(0, 0, kTipSide, kTipSide);
        tipGlass.transform = CGAffineTransformMakeRotation(M_PI_4);
        [pane.contentView addSubview:tipGlass];
    }
    BOOL out = objc_getAssociatedObject(popup, &kOutKey) != nil, hide = !arrow || (!out && fading(popup));
    if (tipGlass.hidden != hide) tipGlass.hidden = hide;
    CGFloat in = out ? 0 : tip.y < CGRectGetMidY(body) ? kTipSide : -kTipSide;
    CGPoint middle = CGPointMake(tip.x - frame.origin.x, tip.y - frame.origin.y + in);
    if (!CGPointEqualToPoint(tipGlass.center, middle)) tipGlass.center = middle;
}

static void dressPopup(UIView *popup) {
    if (popup.bounds.size.width < 1 || popup.bounds.size.height < 1) return;
    UIView *card = cardOf(popup);
    if (!card) return;
    if (SGBelowiOS26()) SGRGlassPaneIn(card, &kPaneKey, kPopupRadius);
    else systemPane(popup, card);
    card.backgroundColor = UIColor.clearColor;
    if (!SGBelowiOS26()) return;

    SGForEachView(popup, ^(UIView *view) {
        if (SGClassEndsWith(view.class, @"ChevronView") && view.bounds.size.width > 1) {
            SGRGlassInside(view, &kChevronKey, kChevronSide);
        } else if ([view.accessibilityIdentifier isEqualToString:@"dna-blend-button-cta"]) {
            view.layer.borderWidth = 0;
            SGRGlassFlatBox(view, &kButtonKey, NO);
        }
    });
}

%group SGRSongDNAPopup
%hook SGRDNAPopupView
- (void)layoutSubviews {
    %orig;
    dressPopup((UIView *)self);
}

- (void)setAlpha:(CGFloat)alpha {
    %orig;
    if (SGBelowiOS26()) return;
    keepArrowIn((UIView *)self);
    if (alpha >= 1) letArrowOut((UIView *)self, 0);
}

- (void)didMoveToWindow {
    %orig;
    UIView *popup = (UIView *)self;
    if (!popup.window) return;
    if (!SGBelowiOS26()) {
        keepArrowIn(popup);
        letArrowOut(popup, 0);
    }
    SGRRepeatViewPass(popup, @[@0.0, @0.1, @0.3, @0.7], ^(UIView *v) { dressPopup(v); });
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    Class popup = SGRSwiftClass(@"SongDNA_MapKit", @"DNAPopupView");
    if (!popup) {
        SGLog(@"class SongDNA_MapKit.DNAPopupView not found, the contributor pop-up keeps Spotify's grey");
        return;
    }
    %init(SGRSongDNAPopup, SGRDNAPopupView = popup);
}
