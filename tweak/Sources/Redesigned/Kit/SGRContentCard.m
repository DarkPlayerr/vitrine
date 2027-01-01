#import "Core/SGCore.h"
#import "SGRContentCard.h"
#import "SGRTokens.h"

UIColor *SGRCardFilm(void) {
    static UIColor *film;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        film = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
            return [UIColor colorWithWhite:1 alpha:traits.accessibilityContrast == UIAccessibilityContrastHigh ? 0.16 : 0.12];
        }];
    });
    return film;
}

BOOL SGRIsCardGray(CGColorRef color) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    // Through UIColor, as the color can be a gray of two components.
    if (!color || ![[UIColor colorWithCGColor:color] getRed:&r green:&g blue:&b alpha:&a] || a < 0.95) return NO;
    return r > 0.12 && r < 0.19 && fabs(r - g) < 0.01 && fabs(g - b) < 0.01;
}

// The white film Spotify paints some cards with, 14 or 16%.
static BOOL isWhiteFilm(CGColorRef color) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (!color || ![[UIColor colorWithCGColor:color] getRed:&r green:&g blue:&b alpha:&a]) return NO;
    return a > 0.07 && a < 0.21 && MIN(r, MIN(g, b)) > 0.98;
}

static BOOL isSpotifys(UIView *view) {
    return view.backgroundColor != SGRCardFilm() && (SGRIsCardGray(view.layer.backgroundColor) || isWhiteFilm(view.layer.backgroundColor));
}

// SGRPageSecondary is 3.8:1 on the film over the lightest field a page has, this 4.7:1.
static UIColor *cardSecondary(void) {
    static UIColor *color;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ color = [UIColor colorWithWhite:1 alpha:0.85]; });
    return color;
}

// A gray of Spotify's or SGRPageSecondary, neither white nor a color.
static BOOL isDimText(UIColor *color) {
    CGFloat r, g, b, a;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) return NO;
    return r > 0.6 && fabs(r - g) < 0.01 && fabs(g - b) < 0.01 && r * a < 0.84;
}

static void liftText(UIView *card) {
    SGForEachView(card, ^(UIView *v) {
        if ([v isKindOfClass:UILabel.class]) {
            if (isDimText(((UILabel *)v).textColor)) ((UILabel *)v).textColor = cardSecondary();
        } else if ([v isKindOfClass:UITextView.class]) {
            // The artist's biography, in one text with its white "show more".
            NSTextStorage *text = ((UITextView *)v).textStorage;
            NSMutableArray<NSValue *> *dim = [NSMutableArray array];
            [text enumerateAttribute:NSForegroundColorAttributeName inRange:NSMakeRange(0, text.length) options:0 usingBlock:^(UIColor *color, NSRange range, BOOL *stop) {
                if (color && isDimText(color)) [dim addObject:[NSValue valueWithRange:range]];
            }];
            for (NSValue *range in dim) [text addAttribute:NSForegroundColorAttributeName value:cardSecondary() range:range.rangeValue];
        }
    });
}

void SGRRoundCard(UIView *card) {
    CALayer *layer = card.layer;
    if (layer.cornerRadius != SGRRadiusCard) layer.cornerRadius = SGRRadiusCard;
    if (![layer.cornerCurve isEqualToString:kCACornerCurveContinuous]) layer.cornerCurve = kCACornerCurveContinuous;
}

void SGRDressCard(UIView *card) {
    CGFloat width = card.bounds.size.width;
    if (width < 1) return;
    SGRRoundCard(card);
    BOOL filmed = card.backgroundColor == SGRCardFilm();
    // Read off the layers, so a gray Spotify paints again goes on the next pass. One film only: the card's own has the
    // whole of it, under a picture too, so nothing inside adds a second.
    if (isSpotifys(card)) {
        card.backgroundColor = SGRCardFilm();
        filmed = YES;
    }
    for (UIView *sub in card.subviews) {
        if (![sub isMemberOfClass:UIView.class] || sub.bounds.size.width < width - 2 || !isSpotifys(sub)) continue;
        sub.backgroundColor = UIColor.clearColor;
        if (!filmed) card.backgroundColor = SGRCardFilm();
        filmed = YES;
    }
    if (filmed) liftText(card);
}
