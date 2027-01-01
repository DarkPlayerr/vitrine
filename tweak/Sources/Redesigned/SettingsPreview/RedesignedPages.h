// The redesign's pages as it lays them out: what the previews of its settings pages show
// (Shared/SettingsPreview/PagePreview.h). Main thread only.
#import "Shared/SettingsPreview/PagePreview.h"

void SGRDrawHome(SGPreviewCanvas *page);
void SGRDrawLibrary(SGPreviewCanvas *page);
void SGRDrawSearch(SGPreviewCanvas *page);
void SGRDrawPlaylist(SGPreviewCanvas *page);
void SGRDrawAlbum(SGPreviewCanvas *page);
void SGRDrawArtist(SGPreviewCanvas *page);

// What the Appearance page sets, on an album's page. `glass`: what the stored look of the glass is made of.
void SGRDrawAppearance(SGPreviewCanvas *page);

// The mini player as its switches have it, over the foot of a page `wide` across, at the top of a strip 72 tall.
void SGRDrawMiniPlayer(SGPreviewCanvas *page, CGFloat wide);

UIViewController *SGRSearchSettingsPage(NSArray<SGModRow *> *rows);   // App/ModSettings.x has the rows
