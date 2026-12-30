#import "SGPlayerControlsPreview.h"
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
    UIView *_artwork, *_queueSample, *_record, *_progress, *_progressFill, *_markers[2], *_volumeTrack, *_volumeFill, *_outline;
    UILabel *_heading, *_artworkLabel, *_lyrics, *_quality, *_deviceName;
    UIImageView *_shuffle, *_previous, *_play, *_next, *_repeat, *_add, *_queue, *_share, *_device, *_speaker;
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
    _artwork.backgroundColor = SGColorRGB(0x5274BD);
    _artwork.layer.cornerRadius = 7;
    _artwork.clipsToBounds = YES;
    _artwork.accessibilityIdentifier = @"preview-artwork";
    _record = [UIView new];
    _record.backgroundColor = SGColorRGB(0x91B6ED);
    [_artwork addSubview:_record];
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
    _heading = text(@"Player preview", UIColor.whiteColor);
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
    _artworkLabel.text = SGL(queue ? @"Queue" : @"Artwork");
    _lyrics.text = SGL(next.redesigned ? @"Lyrics line" : @"Lyrics preview");
    _lyrics.hidden = !next.lyrics; _quality.hidden = !next.quality;
    for (NSUInteger i = 0; i < 2; i++) _markers[i].hidden = !next.choruses;
    _volumeTrack.hidden = _speaker.hidden = !next.volume;
    _shuffle.hidden = !next.shuffle; _repeat.hidden = !next.repeat;
    _add.hidden = !next.add; _queue.hidden = !next.queue; _share.hidden = !next.share; _device.hidden = !next.device;
    _deviceName.hidden = !next.device || !next.deviceName;
    UIColor *cover = SGColorRGB(0x91B6ED), *ordinary = UIColor.whiteColor;
    for (UIImageView *button in @[_shuffle, _repeat, _add, _queue, _device]) button.tintColor = next.coverColor ? cover : ordinary;
    if (next.litDevice) _device.tintColor = SGAccentMark();
    // This is a representative public-symbol sample: no proprietary glyphs are drawn. The setting is still
    // reflected in the highlighted controls, not falsely presented as the exact host's icons.
    _buttons.accessibilityValue = next.spotifyIcons ? SGL(@"Spotify's icons") : nil;
    UIColor *base = next.redesigned || next.artworkBackdrop ? SGColorRGB(0x26415F) : SGColorRGB(0x191919);
    _backdrop.colors = @[(id)base.CGColor, (id)SGColorRGB(0x151B28).CGColor];
    _artwork.layer.borderWidth = next.glassHeader ? 1 : 0;
    _artwork.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.5].CGColor;
    _outline.hidden = part == SGPreviewNone;
    _outline.layer.borderColor = SGAccentMark().CGColor;
    NSArray *focusNames = @[@"Player preview", @"Artwork", next.redesigned ? @"Lyrics line" : @"Lyrics preview", @"Streaming quality", @"Controls", @"Volume", @"Connect to a device", @"Controls"];
    self.accessibilityValue = SGL(focusNames[(NSUInteger)part]);
    [self setNeedsLayout];
    return part != SGPreviewNone;
}

- (CGSize)sizeThatFits:(CGSize)size { return CGSizeMake(size.width, _state.redesigned ? 202 : 162); }

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    if (width <= 0 || height <= 0) return;
    CGFloat u = MIN(1, height / (_state.redesigned ? 202 : 162)), inset = 14, across = MAX(1, width - inset * 2);
    CGFloat buttonsY = _state.redesigned ? 102 : 91, footerY = _state.redesigned ? 133 : 124;
    CGFloat art = 44 * u, titleX = inset + art + 10;
    BOOL mirrored = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGRect (^position)(CGFloat, CGFloat, CGFloat, CGFloat) = ^CGRect(CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
        return CGRectMake(mirrored ? width - x - w : x, y * u, w, h * u);
    };
    _backdrop.frame = self.bounds;
    _artwork.frame = _queueSample.frame = position(inset, 9, art, 44);
    _record.frame = CGRectMake(art * 0.36, art * 0.12, art * 0.52, art * 0.52);
    _record.layer.cornerRadius = CGRectGetWidth(_record.frame) / 2;
    for (NSUInteger i = 0; i < _queueSample.subviews.count; i++) {
        UIView *line = _queueSample.subviews[i];
        line.frame = CGRectMake(5 * u, (6 + i * 8) * u, art * (i % 2 ? 0.5 : 0.72), 3 * u);
    }
    _heading.font = [UIFont boldSystemFontOfSize:15 * u];
    _artworkLabel.font = _lyrics.font = [UIFont systemFontOfSize:12 * u weight:UIFontWeightMedium];
    _quality.font = _deviceName.font = [UIFont systemFontOfSize:10 * u];
    _heading.frame = position(titleX, 10, MAX(1, width - titleX - inset), 21);
    _artworkLabel.frame = position(titleX, 31, MAX(1, width - titleX - inset), 18);
    _lyrics.frame = position(inset, 58, across, 17);
    _progress.frame = position(inset, 79, across, 4);
    _progressFill.frame = CGRectMake(0, 0, across * 0.42, 4 * u);
    for (NSUInteger i = 0; i < 2; i++) _markers[i].frame = CGRectMake(across * (i ? 0.74 : 0.33), 0, 3, 4 * u);
    _quality.frame = position(inset, 85, across, 14);
    _buttons.frame = position(inset, buttonsY, across, 26);
    _footer.frame = position(inset + across * 0.16, footerY, across * 0.68, 18);
    _deviceName.frame = position(inset + across * 0.5, 151, across * 0.5, 13);
    _speaker.frame = position(inset, 172, 18 * u, 17);
    _volumeTrack.frame = position(inset + 24, 178, MAX(1, across - 24), 4);
    _volumeFill.frame = CGRectMake(0, 0, CGRectGetWidth(_volumeTrack.bounds) * 0.65, 4 * u);

    CGRect focus = CGRectNull;
    switch (_focus) {
        case SGPreviewArtwork: focus = position(inset, 7, across, 48); break;
        case SGPreviewLyrics: focus = position(inset, 56, across, 20); break;
        case SGPreviewProgress: focus = position(inset, 77, across, 23); break;
        case SGPreviewButtons: focus = position(inset, buttonsY - 2, across, 32); break;
        case SGPreviewDevices: focus = position(inset, footerY - 2, across, _state.redesigned ? 34 : 24); break;
        case SGPreviewFooter: focus = position(inset, footerY - 2, across, 24); break;
        case SGPreviewVolume: focus = position(inset, 169, across, 22); break;
        default: break;
    }
    if (!CGRectIsNull(focus)) _outline.frame = CGRectInset(focus, -4, -2);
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
            [preview.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:12],
            [preview.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-12],
            [preview.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor constant:10],
            [preview.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-10],
            [preview.heightAnchor constraintEqualToConstant:[preview sizeThatFits:CGSizeZero].height],
        ]];
        return cell;
    };
    return row;
}
