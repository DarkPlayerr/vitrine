#import "Settings/SGModPage.h"
#import "Shared/Fonts/Fonts.h"

// The font the Font card has chosen, for the page's preview to be set in.
@interface SGAppearancePreviewFont : NSObject <SGFontPreview>
@end

// Appearance under one preview of what the page sets, in the stored look: the accent, the background, the covers, the
// glass, the save button, the typeface. Nothing of the app's own changes with it.
SGModPage *SGAppearancePageWithPreview(BOOL redesigned, NSArray<SGModSection *> *sections, SGAppearancePreviewFont *font);
