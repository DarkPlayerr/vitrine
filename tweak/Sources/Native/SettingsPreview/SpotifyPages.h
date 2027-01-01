// Spotify's own pages as its 9.2.10 draws them, with the native look's tweaks on them: what the previews of the native
// settings pages show (Shared/SettingsPreview/PagePreview.h). Main thread only.
#import "Shared/SettingsPreview/PagePreview.h"

void SGDrawHome(SGPreviewCanvas *page);
void SGDrawLibrary(SGPreviewCanvas *page);
void SGDrawPlaylist(SGPreviewCanvas *page);
void SGDrawAlbum(SGPreviewCanvas *page);
void SGDrawArtist(SGPreviewCanvas *page);
void SGDrawPlayer(SGPreviewCanvas *page);
void SGDrawLyrics(SGPreviewCanvas *page);
void SGDrawAppearance(SGPreviewCanvas *page);
void SGDrawMiniPlayer(SGPreviewCanvas *page);
// The bar with these tabs: each @{@"title": NSString, @"icon": UIView}, the first one chosen, and how many of the last stand apart.
void SGDrawTabBar(SGPreviewCanvas *page, NSArray<NSDictionary *> *tabs, NSInteger apart);
