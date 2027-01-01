// A card in a page's content, from iOS 26: the artist's About, a podcast's trailer, a concert (Pages/ContentCards.x). It is
// content, not a control over it, so it is no glass: a white film a step lighter than whatever field is under it, the
// Kit's card corners, and its gray text made lighter to read on the film.
//
// Threading: main thread only.
#import <UIKit/UIKit.h>

// The step SGRElevated takes toward white, as a film, so that it follows the field as its color arrives and darkens down
// the page. Nothing shows through but that one color, so Reduce Transparency changes nothing.
UIColor *SGRCardFilm(void);
// An opaque neutral between #1F1F1F and #303030, what Spotify paints a card.
BOOL SGRIsCardGray(CGColorRef color);
// Spotify's paint off `card` and the views as large as it right inside it, and the film on. A card whose paint is no gray
// or white film of Spotify's (a color of its own) keeps it. Cheap to call on every pass, in a window or not.
void SGRDressCard(UIView *card);
// The corners alone.
void SGRRoundCard(UIView *card);
