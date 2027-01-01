// Redesign, iOS 26 and later: the cards in Spotify's pages with the look of the artist's About (Kit/SGRContentCard.h), and
// the outlined buttons beside them filled as that page's are (SGRFlatEncoreCapsule).
//
// Trees (9.2.10, 2027-01-01). Each card is an InteractableLayoutBackingButton, r=8, clips:
//   Components.UI.GatedUpsellBanner         a podcast's episodes for subscribers, 370x48, #282828 on the button
//   PodcastTrailerCard                      a podcast's trailer, 370x84, its paint on the first view in it
//   Components.UI.EventCardActionsSmall     Live Events' first concert, 402x142, #1F1F1F on the first view in it, from
//                                           edge to edge of the screen
//   Components.PromoV1Card                  Home's promotion, 370x148, a white 14% on the button
// The concerts' own promotion (Components.LiveEventsPromotionCard, a LiveEventsPromotionCardControl) is purple, which it
// keeps: only its corners change.
//
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"

static BOOL isCard(NSString *identifier) {
    static NSSet<NSString *> *cards;
    if (!cards) cards = [NSSet setWithObjects:@"Components.UI.GatedUpsellBanner", @"PodcastTrailerCard", @"Components.UI.EventCardActionsSmall", @"Components.PromoV1Card", nil];
    return identifier && [cards containsObject:identifier];
}

// A card as wide as the page comes in to the page's margins, by the constraints that hold it to its edges.
static void insetCard(UIView *card) {
    UIView *host = card.superview;
    if (!host.window || card.bounds.size.width < host.window.bounds.size.width - 1) return;
    for (NSLayoutConstraint *edge in host.constraints) {
        if (edge.constant != 0 || edge.firstAttribute != edge.secondAttribute) continue;
        NSLayoutAttribute side = edge.firstAttribute;
        BOOL leading = side == NSLayoutAttributeLeading || side == NSLayoutAttributeLeft;
        if (!leading && side != NSLayoutAttributeTrailing && side != NSLayoutAttributeRight) continue;
        BOOL first = edge.firstItem == card && edge.secondItem == host;
        if (!first && !(edge.firstItem == host && edge.secondItem == card)) continue;
        edge.constant = first == leading ? SGRSideMargin : -SGRSideMargin;
    }
}

// Encore's outlined button is on many screens: the one of an empty list of concerts has an identifier of its own, the one
// under a profile's playlists only the element it is in.
static BOOL isPageButton(UIView *button) {
    NSString *identifier = button.accessibilityIdentifier;
    if ([identifier isEqualToString:@"EmptyState.action"]) return YES;
    if (![identifier isEqualToString:@"Encore.Button.Secondary"]) return NO;
    UIView *element = button.superview.superview;
    return element && [NSStringFromClass(element.class) containsString:@"ProfileSeeAllPlaylistsElement"];
}

%ctor {
    if (!SGRedesignedUI() || SGBelowiOS26()) return;
    SGRPassView(SGRSwiftClass(@"LegacyUI_ECMCoreKit", @"InteractableLayoutBackingButton"), ^(UIView *card) {
        if (!isCard(card.accessibilityIdentifier)) return;
        insetCard(card);
        SGRDressCard(card);
    });
    SGRPassView(SGRSwiftClass(@"LiveEvents_ElementKit", @"LiveEventsPromotionCardControl"), ^(UIView *card) { SGRRoundCard(card); });
    SGRPassView(NSClassFromString(@"_TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button9Secondary"), ^(UIView *button) {
        if (isPageButton(button)) SGRFlatEncoreCapsule(button, NO);
    });
}
