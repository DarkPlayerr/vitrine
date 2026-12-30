#import "PlayerContextPreview.h"
#import "Player.h"
#import "PlayerChorus.h"
#import "PlayerQuality.h"
#import "Core/SGCore.h"

// Preference semantics are the same as the existing switches on PlayerSettings.m. In particular SGEnabled
// reads a switch that defaults on, and SGHidden an option that defaults off.
SGPlayerPreviewState SGRPlayerControlsPreviewState(void) {
    return (SGPlayerPreviewState){
        .redesigned = YES,
        .queueInCover = SGEnabled(SGRKeyPlayerQueue), .lyrics = SGEnabled(SGRKeyPlayerLyricLine),
        .quality = SGHidden(SGRKeyPlayerQuality), .choruses = SGEnabled(SGRKeyPlayerChoruses),
        .volume = SGEnabled(SGRKeyPlayerVolume), .shuffle = !SGHidden(SGRKeyPlayerHideShuffle),
        .repeat = !SGHidden(SGRKeyPlayerHideRepeat), .add = YES, .queue = YES, .share = YES, .device = YES,
        .deviceName = SGHidden(SGRKeyPlayerDeviceName), .litDevice = SGEnabled(SGRKeyPlayerLitDevice),
        .coverColor = SGHidden(SGRKeyPlayerFollowsCover), .spotifyIcons = SGHidden(SGRKeyPlayerSpotifyIcons),
    };
}

@implementation SGRPlayerContextPreview {
    UIView *_background;
    UISegmentedControl *_selector;
    SGPlayerControlsPreview *_controls;
}

- (instancetype)initWithBackground:(UIView *)background provider:(SGPlayerPreviewStateProvider)provider {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    self.accessibilityIdentifier = @"player-context-preview";
    _background = background;
    _controls = [[SGPlayerControlsPreview alloc] initWithProvider:provider];
    _selector = [[UISegmentedControl alloc] initWithItems:@[SGL(@"Background"), SGL(@"Controls")]];
    _selector.selectedSegmentIndex = 0;
    _selector.accessibilityLabel = SGL(@"Player preview");
    _selector.accessibilityIdentifier = @"player-preview-mode";
    [_selector addTarget:self action:@selector(modePicked) forControlEvents:UIControlEventValueChanged];
    [self addSubview:_selector];
    [self addSubview:_background];
    return self;
}

- (SGPlayerControlsPreview *)controls { return _controls; }
- (NSInteger)mode { return _selector.selectedSegmentIndex; }

- (void)selectMode:(NSInteger)mode {
    mode = mode == 1 ? 1 : 0;
    _selector.selectedSegmentIndex = mode;
    UIView *active = mode == 0 ? _background : _controls;
    UIView *inactive = mode == 0 ? _controls : _background;
    if (active.superview == self) return;
    // The existing moving background leaves its window rather than continuing to work beneath another preview.
    [inactive removeFromSuperview];
    [self addSubview:active];
    if (mode == 0 && self.backgroundShown) self.backgroundShown();
    if (mode == 1) [_controls refresh];
    [self setNeedsLayout];
}

- (void)refreshAfterSettingsChangePreferBackground:(BOOL)backgroundChanged {
    BOOL controlsChanged = [_controls refresh];
    if (backgroundChanged) [self selectMode:0];
    else if (controlsChanged) [self selectMode:1];
}

- (void)modePicked { [self selectMode:self.mode]; }

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    _selector.frame = CGRectMake(0, 0, width, 32);
    _background.frame = _controls.frame = CGRectMake(0, 42, width, MAX(1, height - 42));
}
@end
