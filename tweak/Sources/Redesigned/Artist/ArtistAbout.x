// Artist redesign: the About card on the field's color. Spotify draws it as a card painted #282828 with its corners at 16, the
// biography's part of it painted the same again, a gray block on the artist's field. Here both paints go;
// the picture at its top and the card's corners stay.
//
// From iOS 26 the card is content, not a control over it, so it is no glass: a white film a step lighter than the field
// under it, whatever color that is, with the gray text made lighter to read on it. Follow is a flat capsule there
// (SGRFlatCapsule), and so are the other outlined buttons of the page, Show more and See discography under its lists.
// Before iOS 26 the caption is a pane of the sheets' glass and Follow stands on a glass capsule.
//
// Tree: Creator_ECMKit.CreatorBiographyCardLayout (a private class) 382x452.5, r=16, clips, bg #282828, holding the
// picture and, at its foot, a plain UIView 382x166 bg #282828 with the rank, the name, Follow, the listeners and the
// biography.
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Artist.h"

#pragma mark - below iOS 26

// Spotify's card gray: an opaque neutral between #202020 and #303030.
static BOOL isCardGray(CGColorRef color) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    // Through UIColor, as the color can be a gray of two components.
    if (!color || ![[UIColor colorWithCGColor:color] getRed:&r green:&g blue:&b alpha:&a] || a < 0.95) return NO;
    return r > 0.12 && r < 0.19 && fabs(r - g) < 0.01 && fabs(g - b) < 0.01;
}

static char kAboutCardKey, kButtonGlassKey, kInfoPaneKey, kInfoDimKey;

// An Encore secondary button in the card (Follow): a ring drawn as a shape layer the size of its first subview. The
// ring goes and the button stands on a glass capsule, as Spotify's other outlined buttons do (Kit/SGRCallToAction.x).
static void dressButton(UIView *button) {
    UIView *face = button.subviews.firstObject;
    if (!face || face.bounds.size.width < 1 || button.bounds.size.width < 1) return;
    // Spotify owns the Follow/Following width. Keep the pane in the button's
    // own bounds, not in the secondary button's old face frame.
    button.backgroundColor = UIColor.clearColor;
    button.layer.backgroundColor = NULL;
    face.backgroundColor = UIColor.clearColor;
    face.layer.backgroundColor = NULL;
    button.layer.borderWidth = 0;
    face.layer.borderWidth = 0;
    for (CALayer *layer in face.layer.sublayers) {
        NSString *type = NSStringFromClass(layer.class);
        if ([type containsString:@"BackgroundLayer"]) {
            layer.opacity = 0; // Encore's original gray plate and offset ring
        } else if ([layer isKindOfClass:CAShapeLayer.class] &&
                   layer.bounds.size.width >= face.bounds.size.width * 0.65) {
            CAShapeLayer *ring = (CAShapeLayer *)layer;
            if (ring.strokeColor) ring.strokeColor = UIColor.clearColor.CGColor;
        }
    }
    // The glass key is per actual button. SGRGlassCapsuleInside resizes it
    // on every Follow/Following change, with no manual width mutation.
    SGRGlassCapsuleInside(button, &kButtonGlassKey, button.bounds.size, NO);
    SGRUnclipUpTo(button, ^BOOL(UIView *v) {
        // Stop BEFORE the outer card. Unclipping the BiographyCardLayout itself
        // lost its 16pt rounded corners after toggling Follow.
        return SGClassEndsWith(v.superview.class, @"CreatorBiographyCardLayout");
    });
}

static BOOL onArtistCard(UIView *button) {
    for (UIView *v = button.superview; v; v = v.superview) {
        if (SGClassEndsWith(v.class, @"CreatorBiographyCardLayout")) return YES;
        if ([v isKindOfClass:UICollectionView.class]) break;
    }
    return NO;
}

static void dressAbout(UIView *card) {
    if (!card.window || card.bounds.size.width < 1) return;
    // Photo and caption are different sibling views. Put glass ONLY under
    // the short caption at the bottom, not behind the full photo/card.
    UIView *info = nil;
    for (UIView *sub in card.subviews) {
        if (![sub isMemberOfClass:UIView.class]) continue;
        if (sub.bounds.size.width < card.bounds.size.width - 2 || sub.bounds.size.height < 75) continue;
        if (sub.frame.origin.y < card.bounds.size.height * 0.45) continue;
        if (!isCardGray(sub.layer.backgroundColor)) continue;
        info = sub;
        break;
    }
    if (!info) return;
    // Preserve the card's native 16pt outer rounding. The info plate gets
    // its own *top* rounded corners where it meets the artist's photo.
    if (isCardGray(card.layer.backgroundColor)) card.backgroundColor = UIColor.clearColor;
    info.backgroundColor = UIColor.clearColor;
    info.layer.backgroundColor = NULL;
    info.layer.cornerRadius = 22;
    info.layer.cornerCurve = kCACornerCurveContinuous;
    UIView *glass = SGRGlassPaneIn(info, &kInfoPaneKey, 22);
    if (glass) SGRDarkenGlass(glass, &kInfoDimKey, 22, 0.35);
    SGForEachView(info, ^(UIView *v) {
        if (SGClassEndsWith(v.class, @"Button9Secondary") &&
            [v.accessibilityIdentifier isEqualToString:@"Curation.FollowButtonElementKit.FollowButton"])
            dressButton(v);
    });
}

#pragma mark - iOS 26 and later

// The step SGRElevated takes toward white, as a film, so that it follows the field as its color arrives and darkens down
// the page. Nothing shows through but that one color, so Reduce Transparency changes nothing.
static UIColor *cardFilm(void) {
    static UIColor *film;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        film = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
            return [UIColor colorWithWhite:1 alpha:traits.accessibilityContrast == UIAccessibilityContrastHigh ? 0.16 : 0.12];
        }];
    });
    return film;
}

// The listeners and the biography: SGRPageSecondary is 3.8:1 on the film over the lightest field a page has, this 4.7:1.
static UIColor *cardSecondary(void) {
    static UIColor *color;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ color = [UIColor colorWithWhite:1 alpha:0.85]; });
    return color;
}

// A gray of Spotify's or SGRPageSecondary, neither white nor a color.
static BOOL isDimText(UIColor *color) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) return NO;
    return r > 0.6 && fabs(r - g) < 0.01 && fabs(g - b) < 0.01 && r * a < 0.84;
}

static void liftText(UIView *card) {
    SGForEachView(card, ^(UIView *v) {
        if ([v isKindOfClass:UILabel.class]) {
            if (isDimText(((UILabel *)v).textColor)) ((UILabel *)v).textColor = cardSecondary();
        } else if ([v isKindOfClass:UITextView.class]) {
            // The biography, in one text with its white "show more".
            NSTextStorage *text = ((UITextView *)v).textStorage;
            NSMutableArray<NSValue *> *dim = [NSMutableArray array];
            [text enumerateAttribute:NSForegroundColorAttributeName inRange:NSMakeRange(0, text.length) options:0 usingBlock:^(UIColor *color, NSRange range, BOOL *stop) {
                if (color && isDimText(color)) [dim addObject:[NSValue valueWithRange:range]];
            }];
            for (NSValue *range in dim) [text addAttribute:NSForegroundColorAttributeName value:cardSecondary() range:range.rangeValue];
        }
    });
}

// Not held back until the card is in a window: the list lays the cell out before, and not always again after.
static void filmAbout(UIView *card) {
    // The film is the card's own, under the picture too, so the two meet with no seam. Read off the layers, so a gray
    // Spotify paints again goes on the next pass.
    if (isCardGray(card.layer.backgroundColor)) card.backgroundColor = cardFilm();
    for (UIView *sub in card.subviews) {
        if ([sub isMemberOfClass:UIView.class] && isCardGray(sub.layer.backgroundColor)) sub.backgroundColor = UIColor.clearColor;
    }
    liftText(card);
}

// The page's outlined buttons, on every pass of theirs, as Spotify draws the ring again when one changes state. Encore's
// outlined button is on many screens: told by its identifier before anything is walked. The player has the same About
// card, which is no part of this page.
static void fillOutlined(UIView *button) {
    NSString *identifier = button.accessibilityIdentifier;
    BOOL follow = [identifier isEqualToString:@"Curation.FollowButtonElementKit.FollowButton"];
    if (!follow && ![identifier isEqualToString:@"Components.UI.ListSectionFooter.Button"]) return;
    // The header's own Follow, which ArtistHeader.x conceals, is on no card.
    if ((follow && !onArtistCard(button)) || !SGRArtistPageOf(button)) return;
    SGRFlatEncoreCapsule(button, follow);
    if (!follow) return;
    // The card may have been filled after its cell's last pass.
    for (UIView *v = button.superview; v; v = v.superview) {
        if (!SGClassEndsWith(v.class, @"CreatorBiographyCardLayout")) continue;
        filmAbout(v);
        break;
    }
}

#pragma mark - the card

// Found by name in the cell the artist's list lays out (ArtistSections.x), which knows the About cell by its
// identifier: a class pass on the card's private class does not run.
void SGRArtistDressAbout(UIView *cell) {
    // The card is 452pt tall; a shorter cell is never it, and is not walked on every pass of the scroll.
    if (cell.bounds.size.height < 300) return;
    UIView *card = objc_getAssociatedObject(cell, &kAboutCardKey);
    if (!card || ![card isDescendantOfView:cell]) {
        card = nil;
        UIView *found = SGFirstView(cell, ^BOOL(UIView *v) {
            return SGClassEndsWith(v.class, @"CreatorBiographyCardLayout");
        });
        card = found;
        objc_setAssociatedObject(cell, &kAboutCardKey, card, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!card) return;
    if (SGBelowiOS26()) dressAbout(card);
    else filmAbout(card);
}

// The Follow control can repaint its ring without laying out the enclosing
// About cell. Reapply on the button's own pass, immediately on each toggle.
%ctor {
    if (!SGRedesignedUI()) return;
    Class secondary = NSClassFromString(@"_TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button9Secondary");
    if (secondary) SGRPassView(secondary, ^(UIView *v) {
        if (!SGBelowiOS26()) fillOutlined(v);
        else if (onArtistCard(v)) dressButton(v);
    });
}
