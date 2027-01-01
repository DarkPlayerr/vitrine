#import "SGAppearancePreview.h"
#import "Core/SGCore.h"
#import "Native/Appearance/Appearance.h"
#import "Native/SettingsPreview/SpotifyPages.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/SettingsPreview/RedesignedPages.h"

@interface SGAppearancePreviewFont ()
@property (nonatomic, copy) UIFont *(^make)(CGFloat size, BOOL bold);
@property (nonatomic, weak) SGPreviewPage *page;
@end

@implementation SGAppearancePreviewFont
- (void)showFont:(UIFont *(^)(CGFloat size, BOOL bold))make {
    self.make = make;
    [self.page redraw:YES];
}

- (void)fontsChanged { [self.page.tableView reloadData]; }
@end

SGModPage *SGAppearancePageWithPreview(BOOL redesigned, NSArray<SGModSection *> *sections, SGAppearancePreviewFont *font) {
    // The section's row keeps `font`, and the page the section.
    SGPreviewPage *page = (SGPreviewPage *)SGPageWithPreview(@"Appearance", SGRestartNote, sections, nil, ^(SGPreviewCanvas *canvas) {
        canvas.typeface = font.make;
        if (redesigned) SGRDrawAppearance(canvas);
        else SGDrawAppearance(canvas);
    });
    page.alsoReads = ^NSString *{ return @(redesigned ? SGRAccentRGB() : SGAccentRGB()).stringValue; };
    font.page = page;
    return page;
}
