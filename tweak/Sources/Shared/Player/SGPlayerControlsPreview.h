#import <UIKit/UIKit.h>
@class SGModRow;

// A representative, noninteractive settings sample. The individual looks supply their own stored values.
typedef struct {
    BOOL redesigned, queueInCover, lyrics, quality, choruses, volume;
    BOOL shuffle, repeat, add, queue, share, device, deviceName, litDevice, coverColor, spotifyIcons;
    BOOL artworkBackdrop, glassHeader;
} SGPlayerPreviewState;

typedef SGPlayerPreviewState (^SGPlayerPreviewStateProvider)(void);

@interface SGPlayerControlsPreview : UIView
- (instancetype)initWithProvider:(SGPlayerPreviewStateProvider)provider;
// YES when a setting changed; the corresponding part is outlined. No player or audio operations.
- (BOOL)refresh;
@end

// A single compact preview next to the native player's visibility settings.
SGModRow *SGPlayerControlsPreviewRow(SGPlayerPreviewStateProvider provider);
