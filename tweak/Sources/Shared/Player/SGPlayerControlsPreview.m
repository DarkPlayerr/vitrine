#import "SGPlayerControlsPreview.h"
#import "../PreviewArtwork/SGPreviewArtwork.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Core/SGCore.h"

typedef NS_ENUM(NSInteger, SGPreviewPart) {
    SGPreviewNone, SGPreviewArtwork, SGPreviewLyrics, SGPreviewProgress, SGPreviewButtons, SGPreviewVolume, SGPreviewDevices, SGPreviewFooter
};

static SGPreviewPart changedPart(SGPlayerPreviewState a, SGPlayerPreviewState b) {
    if (a.queueInCover != b.queueInCover || a.artworkBackdrop != b.artworkBackdrop || a.glassHeader != b.glassHeader) return SGPreviewArtwork;
    if (a.lyrics != b.lyrics) return SGPreviewLyrics;
    if (a.quality != b.quality || a.choruses != b.choruses) return SGPreviewProgress;
    if (a.volume != b.volume) return SGPreviewVolume;
    if (a.deviceName != b.deviceName || a.litDevice != b.litDevice || a.device != b.device) return SGPreviewDevices;
    if (a.shuffle != b.shuffle || a.repeat != b.repeat || a.coverColor != b.coverColor) return SGPreviewButtons;
    if (a.add != b.add || a.queue != b.queue || a.share != b.share || a.spotifyIcons != b.spotifyIcons) return SGPreviewFooter;
    return SGPreviewNone;
}

static NSString *const kDemoPlayerTitle=@"King of the Jungle", *const kDemoPlayerArtist=@"Shanguy";
static NSString *const kDemoPlayerArtwork=@"https://is1-ssl.mzstatic.com/image/thumb/Music125/v4/61/c2/6c/61c26c47-cc11-5c06-6507-a1caaff88161/cover.jpg/600x600bb.jpg";
static UIImageView *glyph(NSString *symbol) {
    UIImageView *image = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
    image.contentMode = UIViewContentModeScaleAspectFit;
    image.tintColor = UIColor.whiteColor;
    return image;
}

static UILabel *text(NSString *title, UIColor *color) {
    UILabel *label = [UILabel new];
    label.text = SGL(title);
    label.textColor = color;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.65;
    return label;
}

@implementation SGPlayerControlsPreview {
    SGPlayerPreviewStateProvider _provider;
    SGPlayerPreviewState _state;
    BOOL _read;
    SGPreviewPart _focus;
    CAGradientLayer *_backdrop;
    UIView *_artwork, *_queueSample, *_progress, *_progressFill, *_markers[2], *_volumeTrack, *_volumeFill, *_outline;
    UILabel *_source, *_heading, *_artworkLabel, *_lyrics, *_quality, *_deviceName;
    UIImageView *_coverImage, *_down, *_more, *_shuffle, *_previous, *_play, *_next, *_repeat, *_add, *_queue, *_share, *_device, *_speaker;
    UIStackView *_buttons, *_footer;
}

- (instancetype)initWithProvider:(SGPlayerPreviewStateProvider)provider {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _provider = [provider copy];
    self.backgroundColor = SGColorRGB(0x171C26);
    self.layer.cornerRadius = 24;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitImage;
    self.accessibilityLabel = SGL(@"Player preview");
    self.accessibilityIdentifier = @"player-controls-preview";

    _backdrop = [CAGradientLayer layer];
    _backdrop.actions = @{@"colors": NSNull.null, @"bounds": NSNull.null, @"position": NSNull.null};
    [_backdrop setStartPoint:CGPointMake(0.1, 0)];
    [_backdrop setEndPoint:CGPointMake(0.9, 1)];
    [self.layer addSublayer:_backdrop];

    _artwork = [UIView new];
    _artwork.backgroundColor = SGColorRGB(0xCF315F);
    _artwork.layer.cornerRadius = 7;
    _artwork.clipsToBounds = YES;
    _artwork.accessibilityIdentifier = @"preview-artwork";
    _coverImage = [UIImageView new];
    _coverImage.contentMode = UIViewContentModeScaleAspectFill;
    _coverImage.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _coverImage.image = SGPreviewCachedArtwork(kDemoPlayerArtwork);
    [_artwork addSubview:_coverImage];
    __weak UIImageView *weakCover = _coverImage;
    SGPreviewLoadArtwork(kDemoPlayerArtwork, ^(UIImage *image){ weakCover.image = image; });
    [self addSubview:_artwork];
    _queueSample = [UIView new];
    _queueSample.backgroundColor = [UIColor colorWithWhite:1 alpha:0.11];
    _queueSample.layer.cornerRadius = 7;
    _queueSample.accessibilityIdentifier = @"preview-queue";
    for (NSUInteger i = 0; i < 4; i++) {
        UIView *line = [UIView new];
        line.backgroundColor = [UIColor colorWithWhite:1 alpha:i % 2 ? 0.35 : 0.8];
        line.layer.cornerRadius = 2;
        [_queueSample addSubview:line];
    }
    [self addSubview:_queueSample];

    UIColor *dim = [UIColor colorWithWhite:1 alpha:0.68];
    _source = text(@"Liked Songs", UIColor.whiteColor);
    _source.textAlignment = NSTextAlignmentCenter;
    _down = glyph(@"chevron.down"); _more = glyph(@"ellipsis");
    [self addSubview:_source]; [self addSubview:_down]; [self addSubview:_more];
    _heading = text(@"Player preview", UIColor.whiteColor); _heading.text=kDemoPlayerTitle;
    _artworkLabel = text(@"Artwork", dim);
    _lyrics = text(@"Lyrics line", UIColor.whiteColor);
    _lyrics.accessibilityIdentifier = @"preview-lyrics";
    _quality = text(@"Streaming quality", dim);
    _quality.accessibilityIdentifier = @"preview-quality";
    _deviceName = text(@"Headphones", dim);
    _deviceName.textAlignment = NSTextAlignmentCenter;
    _deviceName.accessibilityIdentifier = @"preview-device-name";
    for (UIView *view in @[_heading, _artworkLabel, _lyrics, _quality, _deviceName]) [self addSubview:view];

    _progress = [UIView new]; _progress.backgroundColor = [UIColor colorWithWhite:1 alpha:0.27]; _progress.layer.cornerRadius = 2;
    _progress.accessibilityIdentifier = @"preview-progress";
    _progressFill = [UIView new]; _progressFill.backgroundColor = UIColor.whiteColor; _progressFill.layer.cornerRadius = 2;
    [_progress addSubview:_progressFill];
    for (NSUInteger i = 0; i < 2; i++) {
        _markers[i] = [UIView new];
        _markers[i].backgroundColor = UIColor.systemYellowColor;
        _markers[i].accessibilityIdentifier = @"preview-chorus-marker";
        [_progress addSubview:_markers[i]];
    }
    [self addSubview:_progress];

    _shuffle = glyph(@"shuffle"); _shuffle.accessibilityIdentifier = @"preview-shuffle";
    _previous = glyph(@"backward.end.fill");
    _play = glyph(@"play.circle.fill");
    _next = glyph(@"forward.end.fill");
    _repeat = glyph(@"repeat"); _repeat.accessibilityIdentifier = @"preview-repeat";
    _buttons = [[UIStackView alloc] initWithArrangedSubviews:@[_shuffle, _previous, _play, _next, _repeat]];
    _buttons.axis = UILayoutConstraintAxisHorizontal;
    _buttons.distribution = UIStackViewDistributionFillEqually;
    _buttons.alignment = UIStackViewAlignmentFill;
    _buttons.accessibilityIdentifier = @"preview-buttons";
    [self addSubview:_buttons];

    _add = glyph(@"plus.circle"); _add.accessibilityIdentifier = @"preview-add";
    _queue = glyph(@"list.bullet"); _queue.accessibilityIdentifier = @"preview-queue-button";
    _share = glyph(@"square.and.arrow.up"); _share.accessibilityIdentifier = @"preview-share";
    _device = glyph(@"hifispeaker"); _device.accessibilityIdentifier = @"preview-device";
    _footer = [[UIStackView alloc] initWithArrangedSubviews:@[_add, _queue, _share, _device]];
    _footer.axis = UILayoutConstraintAxisHorizontal;
    _footer.distribution = UIStackViewDistributionFillEqually;
    _footer.accessibilityIdentifier = @"preview-footer";
    [self addSubview:_footer];

    _speaker = glyph(@"speaker.wave.2"); _speaker.tintColor = dim;
    _speaker.accessibilityIdentifier = @"preview-volume-icon";
    _volumeTrack = [UIView new]; _volumeTrack.backgroundColor = [UIColor colorWithWhite:1 alpha:0.25];
    _volumeTrack.layer.cornerRadius = 2; _volumeTrack.accessibilityIdentifier = @"preview-volume";
    _volumeFill = [UIView new]; _volumeFill.backgroundColor = UIColor.whiteColor; _volumeFill.layer.cornerRadius = 2;
    [_volumeTrack addSubview:_volumeFill];
    [self addSubview:_speaker]; [self addSubview:_volumeTrack];

    _outline = [UIView new];
    _outline.layer.borderWidth = 1.5;
    _outline.layer.cornerRadius = 8;
    _outline.layer.cornerCurve = kCACornerCurveContinuous;
    _outline.userInteractionEnabled = NO;
    _outline.accessibilityIdentifier = @"preview-focus";
    [self addSubview:_outline];
    [self refresh];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(prefsChanged:) name:NSUserDefaultsDidChangeNotification object:nil];
    return self;
}

- (void)prefsChanged:(NSNotification *)note {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        SGPlayerControlsPreview *preview = weakSelf;
        if (preview.window) [preview refresh];
    });
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window) [self refresh];
}

- (BOOL)refresh {
    if (!_provider) return NO;
    SGPlayerPreviewState next = _provider();
    SGPreviewPart part = _read ? changedPart(_state, next) : SGPreviewNone;
    if (_read && part == SGPreviewNone) return NO;
    _read = YES;
    _state = next; _focus = part;
    BOOL queue = next.redesigned && next.queueInCover;
    _artwork.hidden = queue; _queueSample.hidden = !queue;
    _artworkLabel.text = queue ? SGL(@"Queue") : kDemoPlayerArtist;
    _lyrics.text = SGL(next.redesigned ? @"Lyrics line" : @"Lyrics preview");
    _lyrics.hidden = !next.lyrics; _quality.hidden = !next.quality;
    for (NSUInteger i = 0; i < 2; i++) _markers[i].hidden = !next.choruses;
    _volumeTrack.hidden = _speaker.hidden = !next.volume;
    _shuffle.hidden = !next.shuffle; _repeat.hidden = !next.repeat;
    _add.hidden = !next.add; _queue.hidden = !next.queue; _share.hidden = !next.share; _device.hidden = !next.device;
    _deviceName.hidden = !next.device || !next.deviceName;
    UIColor *cover = SGColorRGB(0xEFA7CC), *ordinary = UIColor.whiteColor;
    for (UIImageView *button in @[_shuffle, _repeat, _add, _queue, _device]) button.tintColor = next.coverColor ? cover : ordinary;
    if (next.litDevice) _device.tintColor = SGAccentMark();
    // This is a representative public-symbol sample: no proprietary glyphs are drawn. The setting is still
    // reflected in the highlighted controls, not falsely presented as the exact host's icons.
    _buttons.accessibilityValue = next.spotifyIcons ? SGL(@"Spotify's icons") : nil;
    UIColor *base = next.redesigned || next.artworkBackdrop ? SGColorRGB(0x8B3E70) : SGColorRGB(0x191919);
    _backdrop.colors = @[(id)base.CGColor, (id)SGColorRGB(0x443A59).CGColor];
    _artwork.layer.borderWidth = next.glassHeader ? 1 : 0;
    _artwork.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.5].CGColor;
    _outline.hidden = part == SGPreviewNone;
    _outline.layer.borderColor = SGAccentMark().CGColor;
    NSArray *focusNames = @[@"Player preview", @"Artwork", next.redesigned ? @"Lyrics line" : @"Lyrics preview", @"Streaming quality", @"Controls", @"Volume", @"Connect to a device", @"Controls"];
    self.accessibilityValue = SGL(focusNames[(NSUInteger)part]);
    [self setNeedsLayout];
    return part != SGPreviewNone;
}

- (CGSize)sizeThatFits:(CGSize)size { return CGSizeMake(size.width, _state.redesigned ? 202 : 250); }

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    if (width <= 0 || height <= 0) return;
    CGFloat u=MIN(1,height/202), inset=MAX(5,width*.065), across=MAX(1,width-2*inset);
    CGFloat art=MIN(across,height*.405);
    CGFloat buttonsY=height*.84, footerY=height*.925;
    BOOL mirrored=self.effectiveUserInterfaceLayoutDirection==UIUserInterfaceLayoutDirectionRightToLeft;
    CGRect (^position)(CGFloat,CGFloat,CGFloat,CGFloat)=^CGRect(CGFloat x,CGFloat y,CGFloat w,CGFloat h) {
        return CGRectMake(mirrored?width-x-w:x,y,w,h);
    };
    _backdrop.frame=self.bounds;
    _artwork.frame=_queueSample.frame=position((width-art)/2,height*.16,art,art);
    _coverImage.frame=_artwork.bounds;
    _source.font=[UIFont systemFontOfSize:MAX(6,width*.047) weight:UIFontWeightSemibold];
    _source.frame=position(inset+across*.16,height*.055,across*.68,height*.055);
    _down.frame=position(inset,height*.066,across*.10,height*.034);
    _more.frame=position(inset+across*.9,height*.066,across*.10,height*.034);
    for (NSUInteger i=0;i<_queueSample.subviews.count;i++) {
        UIView *line=_queueSample.subviews[i];
        line.frame=CGRectMake(art*.1,art*(.15+i*.18),art*(i%2?.5:.72),MAX(2,art*.04));
    }
    _heading.font=[UIFont systemFontOfSize:MAX(6,width*.055) weight:UIFontWeightSemibold];
    _artworkLabel.font=_lyrics.font=[UIFont systemFontOfSize:MAX(6,width*.045) weight:UIFontWeightMedium];
    _quality.font=_deviceName.font=[UIFont systemFontOfSize:MAX(6,width*.04)];
    _heading.frame=position(inset,height*.60,across,height*.055);
    _artworkLabel.frame=position(inset,height*.65,across,height*.045);
    _lyrics.frame=position(inset,height*.695,across,height*.032);
    _progress.frame=position(inset,height*.724,across,MAX(2,width*.014));
    _progressFill.frame=CGRectMake(0,0,across*.42,_progress.bounds.size.height);
    for(NSUInteger i=0;i<2;i++) _markers[i].frame=CGRectMake(across*(i?.74:.33),0,2,_progress.bounds.size.height);
    _quality.frame=position(inset,height*.745,across,height*.042);
    _buttons.frame=position(inset,buttonsY-height*.035,across,height*.065);
    _footer.frame=position(inset,footerY-height*.025,across,height*.046);
    _deviceName.frame=position(inset+across*.48,height*.95,across*.52,height*.037);
    _speaker.frame=position(inset,height*.785,10*u,10*u);
    _volumeTrack.frame=position(inset+14*u,height*.795,MAX(1,across-14*u),2*u);
    _volumeFill.frame=CGRectMake(0,0,_volumeTrack.bounds.size.width*.65,_volumeTrack.bounds.size.height);
    UIView *focused=nil;
    switch (_focus) {
      case SGPreviewArtwork: focused=_artwork.hidden?_queueSample:_artwork; break;
      case SGPreviewLyrics: focused=_lyrics; break;
      case SGPreviewProgress: focused=_progress; break;
      case SGPreviewButtons: focused=_buttons; break;
      case SGPreviewDevices: case SGPreviewFooter: focused=_footer; break;
      case SGPreviewVolume: focused=_volumeTrack; break;
      default: break;
    }
    if(focused) _outline.frame=CGRectInset(focused.frame,-3,-2);
}
@end

SGModRow *SGPlayerControlsPreviewRow(SGPlayerPreviewStateProvider provider) {
    // No action or search result; this is a demonstration next to the controls that actually set the values.
    SGModRow *row = [SGModRow new];
    row.cell = ^UITableViewCell *(UITableView *table) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.backgroundColor = SGCardBackground();
        SGPlayerControlsPreview *preview = [[SGPlayerControlsPreview alloc] initWithProvider:provider];
        preview.translatesAutoresizingMaskIntoConstraints = NO;
        [cell.contentView addSubview:preview];
        [NSLayoutConstraint activateConstraints:@[
            [preview.centerXAnchor constraintEqualToAnchor:cell.contentView.centerXAnchor],
            [preview.widthAnchor constraintEqualToAnchor:preview.heightAnchor multiplier:.462],
            [preview.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor constant:10],
            [preview.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-10],
            [preview.heightAnchor constraintEqualToConstant:[preview sizeThatFits:CGSizeZero].height],
        ]];
        return cell;
    };
    return row;
}
