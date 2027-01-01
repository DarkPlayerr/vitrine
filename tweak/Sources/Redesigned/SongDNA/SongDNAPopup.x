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
// below iOS 26; from 26 its near black, which stood out against the glass, is the tone the glass has over the map.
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

static void systemPane(UIView *card) {
    UIView *glass = SGGlassFor(card, &kPaneKey);
    if (glass.overrideUserInterfaceStyle != UIUserInterfaceStyleDark) glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    if (CGRectEqualToRect(glass.frame, card.bounds)) return;
    glass.userInteractionEnabled = NO;
    glass.accessibilityElementsHidden = YES;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    glass.frame = card.bounds;
    SGShapeGlass(glass, kPopupRadius, NO);
}

// The arrow beside the card: one shape, which Spotify fills with the card's old grey.
static void lightenArrow(UIView *popup) {
    for (UIView *view in popup.superview.subviews) {
        if (!SGClassEndsWith(view.class, @"ArrowView")) continue;
        for (CALayer *layer in view.layer.sublayers) {
            if (![layer isKindOfClass:CAShapeLayer.class]) continue;
            CGColorRef tone = [UIColor colorWithWhite:1 alpha:0.16].CGColor;
            CAShapeLayer *shape = (CAShapeLayer *)layer;
            if (!shape.fillColor || !CGColorEqualToColor(shape.fillColor, tone)) shape.fillColor = tone;
        }
    }
}

static void dressPopup(UIView *popup) {
    if (popup.bounds.size.width < 1 || popup.bounds.size.height < 1) return;
    UIView *card = cardOf(popup);
    if (!card) return;
    if (SGBelowiOS26()) SGRGlassPaneIn(card, &kPaneKey, kPopupRadius);
    else systemPane(card);
    card.backgroundColor = UIColor.clearColor;
    if (!SGBelowiOS26()) {
        lightenArrow(popup);
        return;
    }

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

- (void)didMoveToWindow {
    %orig;
    UIView *popup = (UIView *)self;
    if (!popup.window) return;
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
