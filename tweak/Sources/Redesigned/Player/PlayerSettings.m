// The redesign's Player page in Mod Settings (App/Pages.m opens it in place of the native look's).
//
// It leads with one preview (Shared/SettingsPreview/PagePreview.h) of the whole player as the now playing track shows on
// it. Under it lies what moves with the song (SGRPlayerShowcase): the background chosen on the page, the cover, the
// title, the artist and how far the track has played. Over that, drawn again as they change, are the controls the
// page's switches are about (drawControls). With no track, it shows the last one played (Shared/Player/SGLastTrack.h),
// its cover fetched and its Canvas looked up as the playing one's would be, and with none ever played, Not Playing over
// a gradient of the accent.
//
// The background is the player's own: a field of the same kind (Still, Colors, Fluid), for Animated
// the clip the player is playing (SGRPlayerMotionPreview) in place of the field, or, while the player has
// none, the playing track's clip looked up for the card while it is on screen, Fluid until it comes in and
// for a track with none, as in the player; the clip crosses over the field as it arrives, its poster first
// while its video decodes. And for Visualizer the hills over Fluid held still (SGRPlayerVisualiserPreview),
// moving with the song. It moves under the field's own conditions (in a window, Spotify in front, Reduce
// Motion and Low Power Mode off).
//
// The Background row (BackgroundPictures.m) has a swatch of each background, which scroll sideways, so a name is whole
// in every language, and under them what the one picked does. The Player style row (Theme/SkinPictures.m) has small
// players instead, the Standard one over the background picked. While another style is picked, a row says where the
// background still shows.
//
// Under the header: the rows that follow the choice (Fluid's
// five sliders and their Reset, for Animated and the Visualizer too, which show Fluid, which the card and the player follow as they move, SGRFluid.h), the Mini
// player section (Redesigned/NowPlayingBar/NowPlayingBarSettings.m), then the sections either look shares.
//
// Threading: main thread only.
#import "Core/SGCore.h"
#import "PlayerMenuEditor.h"
#import "Settings/SGModPage.h"
#import "Settings/SGMotion.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRFlow.h"
#import "Redesigned/Kit/SGRFluid.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/SettingsPreview/PagePreview.h"
#import "Player.h"
#import "PlayerChorus.h"
#import "PlayerQuality.h"
#import "Redesigned/Theme/PlayerSkin.h"

// The page the showcase is drawn on, an iPhone 17 Pro's.
static const CGFloat kPageHeight = 874;

@interface SGRPlayerShowcase : UIView <SGPlayerStateObserver>
- (void)reloadTrack;
- (void)artworkChanged;
- (void)reloadBackgroundAnimated:(BOOL)animated;
- (void)reloadCover;
@property (nonatomic, readonly) UIColor *coverColor;   // for Buttons in the cover's color
@property (nonatomic, copy) void (^coverChanged)(void);
@end

@implementation SGRPlayerShowcase {
    SGRArtworkField *_field;
    UIView *_motion, *_visualiser;
    UIView *_fill;   // the cover over the card's top with Full width, nil without
    UIImageView *_cover;
    SGMarqueeLabel *_title, *_artist;
    UILabel *_source, *_elapsed, *_remaining;
    UIView *_progress, *_progressFill;
    UIImageView *_glyphs[5];   // down, more, previous, play, next
    CGFloat _position;
    BOOL _shownCurrent;
    UIImage *_artwork;   // the cover shown, nil while the placeholder is
    NSString *_artworkOf;   // the last track whose cover the card asked for
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.clipsToBounds = YES;
    self.backgroundColor = SGRNeutralField();
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;   // the preview is one picture

    _field = [[SGRArtworkField alloc] initWithFrame:frame];
    _field.showsBackdrop = YES;
    [self addSubview:_field];

    _cover = [UIImageView new];
    _cover.contentMode = UIViewContentModeScaleAspectFill;
    _cover.clipsToBounds = YES;
    _cover.layer.cornerCurve = kCACornerCurveContinuous;
    _cover.tintColor = SGRTertiary();
    _cover.backgroundColor = SGRSolidGlassFill();
    _cover.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightRegular];
    [self addSubview:_cover];

    // The card reads as one image; the words glide as the player's own do.
    _title = [SGMarqueeLabel new];
    _title.textColor = SGRPrimary();
    _title.isAccessibilityElement = NO;
    [self addSubview:_title];
    _artist = [SGMarqueeLabel new];
    _artist.textColor = SGRSecondary();
    _artist.isAccessibilityElement = NO;
    _title.partner = _artist;
    _artist.partner = _title;
    [self addSubview:_artist];

    // The player's slider as it is drawn at rest: a track, and in it a fill up to where the song is.
    _progress = [UIView new];
    _progress.backgroundColor = [UIColor colorWithWhite:1 alpha:0.2];
    _progress.clipsToBounds = YES;
    _progressFill = [UIView new];
    _progressFill.backgroundColor = SGRPrimary();
    [_progress addSubview:_progressFill];
    [self addSubview:_progress];
    _source=[UILabel new]; _source.textAlignment=NSTextAlignmentCenter; _source.textColor=UIColor.whiteColor; _source.adjustsFontSizeToFitWidth=YES;
    _elapsed=[UILabel new]; _remaining=[UILabel new]; _remaining.textAlignment=NSTextAlignmentRight;
    _elapsed.textColor=_remaining.textColor=SGRSecondary();
    for (UILabel *label in @[_source,_elapsed,_remaining]) [self addSubview:label];
    NSArray<NSString *> *symbols = @[@"chevron.down", @"ellipsis", @"backward.fill", @"play.fill", @"forward.fill"];
    for (NSUInteger i = 0; i < symbols.count; i++) {
        UIImageView *glyph = [UIImageView new];
        glyph.contentMode = UIViewContentModeCenter;
        glyph.tintColor = UIColor.whiteColor;
        glyph.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:i < 2 ? 17 : i == 3 ? 44 : 32 weight:UIImageSymbolWeightMedium];
        glyph.image = [UIImage systemImageNamed:symbols[i]];
        if (i < 2) {
            glyph.backgroundColor = [UIColor colorWithWhite:0 alpha:0.15];
            glyph.layer.cornerRadius = 22;
        }
        [self addSubview:glyph];
        _glyphs[i] = glyph;
    }

    SGAddPlayerStateObserver(self);
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(artworkChanged) name:SGRNowPlayingArtworkDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(photoLoaded) name:SGRPlayerPhotoDidLoadNotification object:nil];
    [self reloadTrack];
    [self reloadBackgroundAnimated:NO];
    [self reloadCover];
    return self;
}

// The shape and size the player's cover has, on the card's.
- (void)reloadCover {
    _cover.layer.cornerRadius = SGRPlayerCoverRadius() > 0 ? 12 : 0;
    CGFloat scale = SGRPlayerCoverSize() / 100.0;
    _cover.transform = CGAffineTransformMakeScale(scale, scale);
    [self reloadFill];
}

// Full width as the player has it: the cover over the card's top, under the hills, and none beside the words. A clip covers it.
- (void)reloadFill {
    BOOL fills = _artwork && SGRPlayerCoverFillsFor(SGShownTrackNow().uri);
    _cover.hidden = fills;
    if (fills && !_motion) {
        _fill = SGRPlayerCoverPreview(_fill, _artwork);
        [self insertSubview:_fill aboveSubview:_field];
    } else {
        [_fill removeFromSuperview];
        _fill = nil;
    }
    [self setNeedsLayout];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self reloadTrack];
}

- (void)playerStateDidReport:(SPTPlayerState *)state { if (self.window) [self updateProgress:state]; }
static NSString *showcaseTime(double value) {
    NSInteger t=(NSInteger)MAX(0,floor(isfinite(value)?value:0));
    return [NSString stringWithFormat:@"%ld:%02ld",(long)t/60,(long)t%60];
}
- (void)updateProgress:(SPTPlayerState *)state {
    double length=_shownCurrent?MAX(0,state.duration):0;
    double elapsed=length>0?MIN(length,MAX(0,state.position)):0;
    _position=length>0?elapsed/length:0;
    _elapsed.text=showcaseTime(elapsed); _remaining.text=[@"-" stringByAppendingString:showcaseTime(length-elapsed)];
    _glyphs[3].image = [UIImage systemImageNamed:_shownCurrent && state.isPlaying && !state.isPaused ? @"pause.fill" : @"play.fill"];
    [self setNeedsLayout];
}
- (void)artworkChanged {
    NSString *identity=nil,*uri=nil;
    UIImage *image=SGRNowPlayingArtwork(&uri,&identity);
    SGShownTrack *shown=SGShownTrackNow();
    if (image && shown.current && [shown.uri isEqual:uri]) {
        if (_artwork!=image) [self showArtwork:image identity:identity];
    }
}

- (void)showArtwork:(UIImage *)image identity:(NSString *)identity {
    static UIImage *placeholder;
    static UIColor *tint;
    if (!image && (!placeholder || ![tint isEqual:SGGreen()])) {
        tint = SGGreen();
        placeholder = SGPlaceholderArtwork(tint);
    }
    _cover.image = image ?: placeholder;
    _cover.contentMode = UIViewContentModeScaleAspectFill;
    [_field setArtwork:_cover.image identity:image ? identity : @"placeholder" animated:self.window != nil];
    _artwork = image;
    _coverColor = image ? SGPreviewColorOf(image) : nil;
    [self reloadFill];
    if (self.coverChanged) self.coverChanged();
}

- (void)reloadTrack {
    SPTPlayerState *state = SGPlayerState();
    SGShownTrack *shown = SGShownTrackNow();
    _title.text = shown.title ?: SGL(@"Not Playing");
    _artist.text = shown.artist ?: @"";
    _shownCurrent=shown.current;
    id source=shown.current?state.contextMetadata[@"context_description"]:nil;
    _source.text=[source isKindOfClass:NSString.class]&&[source length]?source:SGL(@"Player");
    [self updateProgress:state];
    // The clip covers the field, and the hills move over it, which then holds still, as in the player.
    _field.motionHeld = state.isPaused || _motion != nil || _visualiser != nil;
    NSString *artURI=nil;
    if (shown.current) SGRRefreshNowPlayingArtworkFromBar();
    UIImage *live=shown.current?SGRNowPlayingArtwork(&artURI,NULL):nil;
    if (live && [shown.uri isEqual:artURI]) {
        [self artworkChanged];
    } else if (shown.artworkURL) {
        // The last track's cover, the placeholder until it comes.
        NSString *uri = shown.uri;
        if (![_artworkOf isEqualToString:uri]) [self showArtwork:nil identity:nil];
        _artworkOf = uri;
        __weak SGRPlayerShowcase *weakSelf = self;
        SGShownTrackArtwork(shown, ^(UIImage *image) {
            SGRPlayerShowcase *showcase = weakSelf;
            SGShownTrack *now = SGShownTrackNow();
            if (image && [now.uri isEqualToString:uri]) {
                [showcase showArtwork:image identity:[@"preview:" stringByAppendingString:uri]];
            }
        });
    } else {
        // Nothing ever played, or the playing track's cover still coming.
        _artworkOf = nil;
        [self showArtwork:nil identity:nil];
    }
    [self setNeedsLayout];
}

// The card on screen with Animated and no clip in it: one is looked up, and shown once it is in.
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window && !_motion && SGRPlayerBackground() == SGRPlayerBackgroundAnimated) [self reloadBackgroundAnimated:NO];
}

// The background chosen, read again; a new one crosses over when animated. The clip is the one playing, or
// looked up, when this is called: a track changed while the page shows keeps the last one until the page
// appears again. A clip is looked up only while the card is in a window.
- (void)reloadBackgroundAnimated:(BOOL)animated {
    SGRPlayerBackgroundKind kind = SGRPlayerBackground();
    __weak SGRPlayerShowcase *weakSelf = self;
    void (^arrived)(void) = !self.window ? nil : ^{
        SGRPlayerShowcase *showcase = weakSelf;
        if (showcase.window && !showcase->_motion && SGRPlayerBackground() == SGRPlayerBackgroundAnimated) [showcase reloadBackgroundAnimated:YES];
    };
    void (^apply)(void) = ^{
        SGRPlayerFieldSetBackground(self->_field, kind);
        [self->_motion removeFromSuperview];
        self->_motion = kind == SGRPlayerBackgroundAnimated ? SGRPlayerMotionPreview(arrived) : nil;
        if (self->_motion) [self insertSubview:self->_motion aboveSubview:self->_field];
        [self->_visualiser removeFromSuperview];
        self->_visualiser = kind == SGRPlayerBackgroundVisualiser ? SGRPlayerVisualiserPreview() : nil;
        if (self->_visualiser) [self insertSubview:self->_visualiser aboveSubview:self->_field];
        self->_field.motionHeld = SGPlayerState().isPaused || self->_motion != nil || self->_visualiser != nil;
        [self reloadFill];
    };
    if (animated && self.window) {
        // A crossfade, which Reduce Motion keeps: nothing moves.
        [UIView transitionWithView:self duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowAnimatedContent
                        animations:apply completion:nil];
    } else {
        apply();
    }
    [self setNeedsLayout];
}

// The page was the first to ask for the picture, which is read off the main thread.
- (void)photoLoaded {
    if (SGRPlayerBackground() == SGRPlayerBackgroundPhoto) [self reloadBackgroundAnimated:YES];
}

// The player's own places on a page this size. The clip runs from the top at its width, and its blur comes in from the
// seam under the controls.
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    CGFloat w = bounds.size.width, h = bounds.size.height, x = 26, width = w - 2 * x;
    BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGRect (^at)(CGFloat, CGFloat, CGFloat, CGFloat) = ^CGRect(CGFloat left, CGFloat y, CGFloat wide, CGFloat tall) {
        return CGRectMake(rtl ? w - left - wide : left, y, wide, tall);
    };
    _field.frame = bounds;
    _field.backdropHeight = h;
    _motion.frame = bounds;
    _visualiser.frame = bounds;
    _fill.frame = CGRectMake(0, 0, w, h * 0.65);
    _cover.bounds = CGRectMake(0, 0, width, width);
    _cover.center = CGPointMake(w / 2, 152 + width / 2);
    _glyphs[0].frame = at(16, 58, 44, 44);
    _glyphs[1].frame = at(w - 60, 58, 44, 44);
    _source.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    _source.frame = CGRectMake(70, 58, w - 140, 44);
    _title.font = [UIFont systemFontOfSize:21 weight:UIFontWeightSemibold];
    _artist.font = [UIFont systemFontOfSize:18];
    _title.frame = at(x, 532, width - 56, 27);
    _artist.frame = at(x, 559, width - 56, 24);
    _progress.frame = CGRectMake(x, 612, width, 6);
    _progress.layer.cornerRadius = 3;
    CGFloat played = round(width * _position);
    _progressFill.frame = CGRectMake(rtl ? width - played : 0, 0, played, 6);
    _elapsed.font = _remaining.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightRegular];
    _elapsed.frame = at(x, 625, 70, 18);
    _remaining.frame = at(w - x - 70, 625, 70, 18);
    _elapsed.textAlignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
    _remaining.textAlignment = rtl ? NSTextAlignmentLeft : NSTextAlignmentRight;
    // Previous, play and next keep their order in every language.
    for (NSUInteger i = 0; i < 3; i++) _glyphs[i + 2].frame = CGRectMake((CGFloat[]){117, 201, 285}[i] - 32, 659, 64, 64);
}

@end

#pragma mark - the page

// The controls over the showcase, which has what moves with the song. Glyphs the accent or the cover colors are `tint`ed.
static void drawControls(SGPreviewCanvas *page, UIColor *coverColor) {
    const CGFloat wide = SGPreviewPageWidth, side = 26;
    BOOL colored = [page on:SGRKeyPlayerFollowsCover], own = SGHidden(SGRKeyPlayerSpotifyIcons);
    UIColor *tint = colored && coverColor ? coverColor : UIColor.whiteColor;
    page.pageColor = UIColor.blackColor;
    // The cover's place, which the showcase fills.
    UIView *cover = [page box:nil at:CGRectMake(side, 152, wide - 2 * side, wide - 2 * side) radius:0];
    for (NSString *key in @[@"Cover shape", @"Cover size", SGKeyHideFullScreenCover]) [page mark:cover as:key];
    if ([page on:SGKeyHideVideoSwitch]) {
        UIView *chip = [page box:nil at:CGRectMake(side - 4, 502, 220, 34) radius:0];
        [page in:chip draw:^{ [page chip:[page nameOf:SGKeyHideVideoSwitch] at:CGPointMake(4, 5) height:24 fill:[UIColor colorWithWhite:1 alpha:0.16] ink:UIColor.whiteColor]; }];
        [page mark:chip as:SGKeyHideVideoSwitch];
    } else {
        [page gone:SGKeyHideVideoSwitch at:502];
    }
    [page symbol:@"plus.circle" at:CGRectMake(wide - side - 40, 536, 44, 44) size:25 color:tint];
    if ([page on:SGRKeyPlayerLyricLine]) [page mark:[page text:@"Across the quiet water" at:CGRectMake(side, 585, wide - 2 * side, 20) size:14 bold:YES] as:SGRKeyPlayerLyricLine];
    else [page gone:SGRKeyPlayerLyricLine at:585];
    if ([page on:SGRKeyPlayerChoruses]) {
        for (NSNumber *at in @[@0.24, @0.52, @0.8]) [page box:[UIColor colorWithWhite:1 alpha:0.4] at:CGRectMake(side + 350 * at.doubleValue, 612, 32, 6) radius:0];
        [page mark:[page box:nil at:CGRectMake(side - 4, 604, wide - 2 * side + 8, 22) radius:0] as:SGRKeyPlayerChoruses];
    } else {
        [page gone:SGRKeyPlayerChoruses at:612];
    }
    if ([page on:SGRKeyPlayerQuality]) {
        UILabel *quality = [page middle:[page note:SGL(@"Lossless") at:CGRectMake(131, 625, 140, 18) size:12]];
        [page mark:quality as:SGRKeyPlayerQuality];
    } else {
        [page gone:SGRKeyPlayerQuality at:625];
    }
    static NSString *const ends[] = {SGRKeyPlayerHideShuffle, SGRKeyPlayerHideRepeat};
    [page unmirrored:^{
        for (NSInteger i = 0; i < 2; i++) {
            if ([page on:ends[i]]) [page mark:[page symbol:i ? @"repeat" : @"shuffle" at:CGRectMake(i ? 336 : 22, 669, 44, 44) size:20 color:tint] as:ends[i]];
            else [page gone:ends[i] at:669];
        }
    }];
    if ([page on:SGRKeyPlayerVolume]) {
        UIView *volume = [page box:nil at:CGRectMake(side - 4, 752, wide - 2 * side + 8, 28) radius:0];
        [page in:volume draw:^{
            CGFloat across = wide - 2 * side + 8;
            [page symbol:@"speaker.fill" at:CGRectMake(0, 0, 24, 28) size:12 color:SGRSecondary()];
            [page symbol:@"speaker.wave.3.fill" at:CGRectMake(across - 28, 0, 28, 28) size:12 color:SGRSecondary()];
            [page box:[UIColor colorWithWhite:1 alpha:0.2] at:CGRectMake(32, 11, across - 68, 6) radius:3];
            [page box:SGRSecondary() at:CGRectMake(32, 11, (across - 68) * 0.6, 6) radius:3];
        }];
        [page mark:volume as:SGRKeyPlayerVolume];
    } else {
        [page gone:SGRKeyPlayerVolume at:752];
    }
    BOOL lit = [page on:SGRKeyPlayerLitDevice];
    [page symbol:own ? @"text.bubble" : @"quote.bubble" at:CGRectMake(68, 800, 44, 44) size:20 color:UIColor.whiteColor];
    UIView *device = [page box:nil at:CGRectMake(141, 800, 120, 62) radius:0];
    [page in:device draw:^{
        CGRect glyph = CGRectMake(38, 0, 44, 44);
        if (own) [page devicesAt:glyph color:lit ? SGRAccent() : tint];
        else [page symbol:@"airplayaudio" at:glyph size:20 color:lit ? SGRAccent() : tint];
        if ([page on:SGRKeyPlayerDeviceName]) [page middle:[page note:@"AirPods Pro" at:CGRectMake(0, 42, 120, 16) size:11]];
    }];
    for (NSString *key in @[SGRKeyPlayerLitDevice, SGRKeyPlayerDeviceName]) [page mark:device as:key];
    UIView *queue = [page symbol:own ? @"line.3.horizontal" : @"list.bullet" at:CGRectMake(290, 800, 44, 44) size:20 color:tint];
    for (NSString *key in @[SGRKeyPlayerQueue, SGRKeyPlayerQueuePreviewCard, SGRKeyPlayerQueueDragHideControls]) [page mark:queue as:key];
    UIView *row = [page box:nil at:CGRectMake(18, 660, wide - 36, 200) radius:0];
    [page mark:row as:SGRKeyPlayerFollowsCover];
    page.y = kPageHeight;
    page.opensAt = 400;   // the foot of the cover and everything from the title to the previous, play and next buttons
}

@interface SGRPlayerPage : SGPreviewPage
@property (nonatomic, strong) SGRPlayerShowcase *showcase;
@property (nonatomic, strong) NSTimer *artworkRetry;
@end

@implementation SGRPlayerPage

- (void)viewDidLoad {
    SGRPlayerShowcase *showcase = [[SGRPlayerShowcase alloc] initWithFrame:CGRectMake(0, 0, SGPreviewPageWidth, kPageHeight)];
    self.showcase = showcase;
    __weak SGRPlayerShowcase *weakShowcase = showcase;
    self.drawing = ^(SGPreviewCanvas *page) { drawControls(page, weakShowcase.coverColor); };
    [super viewDidLoad];
    self.stage.backdrop = showcase;
    __weak typeof(self) weakSelf = self;
    showcase.coverChanged = ^{ [weakSelf redraw:YES]; };
}

// A slider sends many values in a drag, and what it changes is the showcase's: nothing is drawn again for it.
- (void)rowChanged:(SGModRow *)row {
    if (row.number) {
        if ([row.title isEqualToString:@"Cover size"]) [self.stage scrollTo:row.title animated:YES];
        return;
    }
    [super rowChanged:row];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // Customize Player can change all of it while the page is away.
    [self.showcase reloadTrack];
    [self.showcase reloadBackgroundAnimated:NO];
    [self.showcase reloadCover];
}

// Only while this settings page is visible, check the normal mini-player image
// again if its download finished without a layout or artwork notification.
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self.artworkRetry invalidate];
    __weak SGRPlayerPage *weak=self;
    // repeats: Spotify may set the mini-player image without a layout or artwork notification; ends when the settings page leaves its window.
    self.artworkRetry=[NSTimer scheduledTimerWithTimeInterval:.75 repeats:YES block:^(NSTimer *timer) {
        SGRPlayerPage *page=weak;
        if (!page || !page.view.window) { [timer invalidate]; return; }
        if (!SGShownTrackNow().current) return;
        SGRRefreshNowPlayingArtworkFromBar();
        [page.showcase artworkChanged];
    }];
    self.artworkRetry.tolerance=.075;
    SGRRefreshNowPlayingArtworkFromBar(); [self.showcase artworkChanged];
}
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated]; [self.artworkRetry invalidate]; self.artworkRetry=nil;
}
- (void)dealloc { [_artworkRetry invalidate]; }
@end

static SGModRow *fluidSlider(NSString *title, SGRFluidSetting setting, NSString *unit) {
    SGRFluidLimits l = SGRFluidLimitsOf(setting);
    SGModRow *row = SGSliderRow(title, nil, l.least, l.most, l.step, ^double { return SGRFluidValue(setting); },
                       ^(double value) { SGRSetFluidValue(setting, lround(value)); },
                       ^NSString *(double value) { return [NSString stringWithFormat:@"%.0f%@", value, unit]; });
    if (l.standard > l.least && l.standard < l.most) row.neutral = @(l.standard);
    return row;
}

SGModRow *SGRLyricsHideRow(void) {
    SGModRow *row = SGPickRow(@"Hide the controls", @"A few seconds after the last touch, the lyrics take the room",
                                SGRKeyLyricsAutoHide, @[@"Off", @"Everything", @"Keep the title"], SGRLyricsHideMode());
    row.choiceNotes = @[@"The controls stay", @"The lyrics take the whole player", @"The cover, the title and the top row stay; in landscape, the title"];
    return row;
}

UIViewController *SGRPlayerSettingsPage(NSArray *beforeControls, id onPlayer, NSArray *more) {
    __block __weak UITableViewController *weakPage;
    SGModRow *reset = SGEraseRow(@"Reset background sliders", nil, ^{
        SGAskToErase(SGL(@"Reset Background Sliders?"), SGL(@"Speed, warp, blur, saturation and brightness go back to their first values."), SGL(@"Reset"), ^{
            SGRResetFluidSettings();
            [weakPage.tableView reloadData];   // the sliders at once, rather than at the page's next tick
        });
    });
    NSArray<SGModRow *> *fluid = @[
        fluidSlider(@"Speed", SGRFluidSpeed, @"%"), fluidSlider(@"Warp", SGRFluidWarp, @"%"), fluidSlider(@"Blur", SGRFluidBlur, @""),
        fluidSlider(@"Saturation", SGRFluidSaturation, @"%"), fluidSlider(@"Brightness", SGRFluidBrightness, @"%"), reset,
    ];
    // Animated and the Visualizer are over the same Fluid, with the same values.
    for (SGModRow *row in fluid) row.visible = ^BOOL {
        SGRPlayerBackgroundKind kind = SGRPlayerBackground();
        return kind == SGRPlayerBackgroundFluid || kind == SGRPlayerBackgroundAnimated || kind == SGRPlayerBackgroundVisualiser;
    };
    // The Visualizer holds it still.
    fluid.firstObject.visible = ^BOOL {
        return SGRPlayerBackground() == SGRPlayerBackgroundFluid || SGRPlayerBackground() == SGRPlayerBackgroundAnimated;
    };

    SGModRow *choosePhoto = SGActionRow(@"Choose photo", @"Shown behind the whole player", ^{
        SGRPlayerPickPhoto(^{ [[(SGRPlayerPage *)weakPage showcase] reloadBackgroundAnimated:YES]; });
    });
    choosePhoto.visible = ^BOOL { return SGRPlayerBackground() == SGRPlayerBackgroundPhoto; };
    SGModRow *choruses = SGSwitchRow(@"Show choruses", nil, SGRKeyPlayerChoruses);
    SGModRow *queuePreview = SGSwitchRow(@"Queue preview card", @"Shows song or episode details on long press", SGRKeyPlayerQueuePreviewCard);
    queuePreview.visible = ^BOOL { return SGEnabled(SGRKeyPlayerQueue); };
    SGModRow *queueDragHideControls = SGSwitchRow(@"Hide controls while dragging", @"Tucks playback controls away while reordering", SGRKeyPlayerQueueDragHideControls);
    queueDragHideControls.visible = ^BOOL { return SGEnabled(SGRKeyPlayerQueue); };
    choruses.info = @"Marks each chorus on the progress bar and adds a button that goes to the next one, only for songs whose lyrics name the chorus.";
    choruses.changed = ^(BOOL on) { SGRChorusRead(); };
    SGModRow *litDevice = SGSwitchRow(@"Color the device button", @"In the accent color, on headphones, a speaker or another device", SGRKeyPlayerLitDevice);
    litDevice.changed = ^(BOOL on) {
        (void)on;
        SGRPlayerRefreshConnect();
    };
    SGModRow *deviceName = SGOptionRow(@"Device name", @"Under the device button, on headphones, a speaker or another device. Always shown in landscape.", SGRKeyPlayerDeviceName);
    deviceName.changed = ^(BOOL on) { SGRPlayerDeviceNameChanged(); };
    SGModRow *covered = SGStatRow(@"Covered by the player style", nil);
    covered.subtitle = @"The background shows on the lyrics page and wherever the Standard player appears";
    covered.visible = ^BOOL { return SGRPlayerStylePicked() != SGRPlayerStyleStandard; };
    SGModRow *smooth = SGOptionRow(@"Smoother color motion", @"The background's colors drift more smoothly. Uses more battery", SGRKeyFlowSmooth);
    smooth.searchTerms = @[@"Background", @"Colors", @"Frame rate", @"Smooth", @"Battery"];
    smooth.visible = ^BOOL { return SGRPlayerBackground() == SGRPlayerBackgroundColours; };
    NSArray<SGModRow *> *cover = SGRPlayerCoverRows(^{ [[(SGRPlayerPage *)weakPage showcase] reloadCover]; });
    for (SGModRow *row in cover) {
        BOOL (^fits)(void) = row.visible;
        row.visible = ^BOOL { return SGRPlayerStylePicked() == SGRPlayerStyleStandard && (!fits || fits()); };
    }
    NSMutableArray<SGModSection *> *sections = [NSMutableArray arrayWithObjects:
        SGSection(nil, @[SGRPlayerBackgroundRow(^{ [[(SGRPlayerPage *)weakPage showcase] reloadBackgroundAnimated:YES]; }), covered, SGMotionRow(smooth), choosePhoto]),
        SGNotedSection(@"Adjust background", fluid, @"Brightness above 100% can make white text harder to read. A paused song holds the "
                                   @"background still. Animated and Visualizer use these where they show Fluid."),
        SGSection(nil, @[SGRPlayerStyleRow(), SGSwitchRow(@"Landscape player", @"Turn the phone with the player open", SGRKeyLyricsLandscape)]),
        SGSection(nil, cover),
        SGSection(@"Player menu", @[
            SGPageRow(@"Controls", ^{ return SGRPlayerMenuEditor(NO); }),
            SGPageRow(@"Shortcuts", ^{ return SGRPlayerMenuEditor(YES); }),
        ]), nil];
    [sections addObjectsFromArray:beforeControls];
    [sections addObjectsFromArray:@[
        SGNotedSection(@"Controls", @[choruses,
                                      SGOptionRow(@"Streaming quality under the progress bar", nil, SGRKeyPlayerQuality),
                                      SGNeedsRestart(SGSwitchRow(@"Lyrics line", @"The words as they are sung, over the progress bar", SGRKeyPlayerLyricLine)),
                                      SGNeedsRestart(SGFormerly(SGSwitchRow(@"Volume slider", @"Under the controls, for the device that is playing", SGRKeyPlayerVolume), @"Volume")),
                                      SGNeedsRestart(SGFormerly(SGOptionRow(@"Buttons in the cover's color", @"Like, shuffle, repeat, device and queue", SGRKeyPlayerFollowsCover), @"Follow the cover")),
                                      litDevice, deviceName],
                       @"Streaming quality shows nothing while Lossless files is on."),
        SGSection(@"Queue", @[SGSwitchRow(@"Queue in the player", @"The queue button shows it in place of the cover", SGRKeyPlayerQueue),
                              queuePreview, queueDragHideControls]),
        onPlayer,
    ]];
    [sections addObjectsFromArray:more];
    // The background applies at once (SGRPlayerMenuSetBackground).
    SGRPlayerPage *page = [[SGRPlayerPage alloc] initWithTitle:@"Player" intro:nil sections:sections footer:nil];
    weakPage = page;
    return page;
}
