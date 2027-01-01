#import "PagePreview.h"
#import "Shared/PreviewArtwork/SGPreviewArtwork.h"
#import "Shared/Flags/Flags.h"
#import "Shared/Player/SGLastTrack.h"
#import "Settings/SGPageStyle.h"
#import "Core/SGCore.h"
#import "Core/SGGlass.h"
#import <stdatomic.h>

const CGFloat SGPreviewPageWidth = 402;

// The card: its height on a phone as tall as today's, its share of a shorter one's, and the gaps over and under it.
static const CGFloat kTallest = 312, kLeast = 200, kShare = 0.36, kAbove = 12, kBelow = 6, kRadius = 26;

// A part is ringed when this much of the window can hold it.
static const CGFloat kRingMost = 0.96;

static UIFont *pageFont(CGFloat size, BOOL bold) {
    // A picture of the app: in the app's typeface, and at its own size whatever the text size of the page is.
    return [SGPageFont(size, bold) fontWithSize:size];
}

UIColor *SGPreviewColorOf(UIImage *cover) {
    unsigned char rgba[4] = {0};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(rgba, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!context) return UIColor.whiteColor;
    if (cover.CGImage) CGContextDrawImage(context, CGRectMake(0, 0, 1, 1), cover.CGImage);
    CGContextRelease(context);
    if (!cover.CGImage) return UIColor.whiteColor;
    CGFloat hue = 0, saturation = 0, brightness = 0, alpha = 1;
    [[UIColor colorWithRed:rgba[0] / 255.0 green:rgba[1] / 255.0 blue:rgba[2] / 255.0 alpha:1] getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];
    return [UIColor colorWithHue:hue saturation:MIN(saturation, 0.6) brightness:MAX(0.75, brightness) alpha:1];
}

static UIColor *secondLine(void) { return [UIColor colorWithWhite:1 alpha:0.68]; }

static NSString *addressOf(SGPreviewCover cover) {
    switch (cover) {
        case SGPreviewCoverAfterHours: return SGPreviewAfterHoursArtwork;
        case SGPreviewCoverBeauty: return SGPreviewBeautyArtwork;
        case SGPreviewCoverRadicalOptimism: return SGPreviewRadicalOptimismArtwork;
        case SGPreviewCoverArtist: return SGPreviewDuaLipaPhoto;
        default: return SGPreviewStarboyArtwork;
    }
}

// Each cover's own main color, there before the picture is and where there is no connection.
static UIColor *colorOf(SGPreviewCover cover) {
    static const NSInteger colors[] = {0x8E1B33, 0x6B1A14, 0x2A2A2C, 0x0F5B74, 0x7A4630};
    return SGColorRGB(colors[MIN((NSUInteger)cover, 4)]);
}

// What the switch of `row` shows: a flag's row reads on only while the mod forces the flag its way.
static BOOL rowOn(SGModRow *row) {
    if (!row.flag) return SGFlag(row.key, row.defaultOn) != row.inverted;
    id forced = SGFlagOverride(row.key);
    return (forced && [forced boolValue] != row.forceOff) != row.inverted;
}

#pragma mark - a gradient

@interface SGPreviewFade : UIView
@end
@implementation SGPreviewFade
+ (Class)layerClass { return CAGradientLayer.class; }
@end

#pragma mark - the page

@implementation SGPreviewCanvas {
    NSMutableDictionary<NSString *, SGModRow *> *_rows;
    NSMutableDictionary<NSString *, UIView *> *_parts;
    NSMutableDictionary<NSString *, NSNumber *> *_gone;
    UIView *_box;
    BOOL _mirrored;
}

- (instancetype)initWithRows:(NSArray<SGModRow *> *)rows {
    if (!(self = [super initWithFrame:CGRectMake(0, 0, SGPreviewPageWidth, 0)])) return nil;
    _rows = [NSMutableDictionary dictionary];
    _parts = [NSMutableDictionary dictionary];
    _gone = [NSMutableDictionary dictionary];
    for (SGModRow *row in rows) if (row.key) _rows[row.key] = row;
    _box = self;
    _pageColor = UIColor.blackColor;
    _mirrored = UIApplication.sharedApplication.userInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.userInteractionEnabled = NO;
    return self;
}

- (BOOL)on:(NSString *)key {
    SGModRow *row = _rows[key];
    return row && rowOn(row);
}

- (NSString *)nameOf:(NSString *)key { return SGL(_rows[key].title ?: @""); }

- (UIView *)partFor:(NSString *)key { return _parts[key]; }

- (BOOL)knows:(NSString *)key { return _parts[key] || _gone[key]; }

// From the page's top, null for a key no part was drawn for.
- (CGRect)placeOf:(NSString *)key {
    UIView *part = _parts[key];
    if (part) return [part convertRect:part.bounds toView:self];
    return _gone[key] ? CGRectMake(0, _gone[key].doubleValue, 1, 1) : CGRectNull;
}

- (void)mark:(UIView *)view as:(NSString *)key {
    if (key) _parts[key] = view;
}

- (void)gone:(NSString *)key at:(CGFloat)y {
    if (key) _gone[key] = @(y);
}

- (void)in:(UIView *)box draw:(void (^)(void))parts {
    UIView *before = _box;
    _box = box;
    parts();
    _box = before;
}

- (__kindof UIView *)put:(UIView *)view at:(CGRect)frame {
    if (_mirrored) frame.origin.x = _box.bounds.size.width - CGRectGetMaxX(frame);
    view.frame = frame;
    [_box addSubview:view];
    return view;
}

- (void)unmirrored:(void (^)(void))parts {
    BOOL mirrored = _mirrored;
    _mirrored = NO;
    parts();
    _mirrored = mirrored;
}

- (UIFont *)font:(CGFloat)size bold:(BOOL)bold {
    return self.typeface ? [self.typeface(size, bold) fontWithSize:size] : pageFont(size, bold);
}

- (UILabel *)text:(NSString *)text at:(CGRect)frame size:(CGFloat)size bold:(BOOL)bold {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = [self font:size bold:bold];
    label.textColor = UIColor.whiteColor;
    label.textAlignment = _mirrored ? NSTextAlignmentRight : NSTextAlignmentLeft;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.75;
    return [self put:label at:frame];
}

- (UILabel *)note:(NSString *)text at:(CGRect)frame size:(CGFloat)size {
    UILabel *label = [self text:text at:frame size:size bold:NO];
    label.textColor = secondLine();
    return label;
}

- (UILabel *)middle:(UILabel *)label {
    label.textAlignment = NSTextAlignmentCenter;
    return label;
}

- (UIImageView *)symbol:(NSString *)name at:(CGRect)frame size:(CGFloat)size color:(UIColor *)color {
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightMedium];
    UIImageView *view = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name withConfiguration:config]];
    view.tintColor = color;
    view.contentMode = UIViewContentModeCenter;
    return [self put:view at:frame];
}

- (UIView *)box:(UIColor *)color at:(CGRect)frame radius:(CGFloat)radius {
    UIView *view = [UIView new];
    view.backgroundColor = color;
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = radius * 2 < MIN(frame.size.width, frame.size.height) ? kCACornerCurveContinuous : kCACornerCurveCircular;
    view.clipsToBounds = radius > 0;
    return [self put:view at:frame];
}

- (UIView *)fade:(NSArray<UIColor *> *)colors at:(CGRect)frame {
    SGPreviewFade *view = [SGPreviewFade new];
    NSMutableArray *stops = [NSMutableArray array];
    for (UIColor *color in colors) [stops addObject:(id)color.CGColor];
    ((CAGradientLayer *)view.layer).colors = stops;
    return [self put:view at:frame];
}

- (UIView *)picture:(UIImage *)image at:(CGRect)frame radius:(CGFloat)radius {
    UIImageView *view = [[UIImageView alloc] initWithImage:image];
    view.contentMode = UIViewContentModeScaleAspectFill;
    view.clipsToBounds = YES;
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = radius * 2 < frame.size.width ? kCACornerCurveContinuous : kCACornerCurveCircular;
    return [self put:view at:frame];
}

- (UIView *)blank:(NSString *)symbol color:(NSInteger)rgb at:(CGRect)frame radius:(CGFloat)radius {
    UIView *square = [self box:SGColorRGB(rgb) at:frame radius:radius];
    square.clipsToBounds = YES;
    [self in:square draw:^{
        [self fade:@[[UIColor colorWithWhite:1 alpha:0.22], [UIColor colorWithWhite:0 alpha:0.22]] at:square.bounds];
        [self symbol:symbol at:square.bounds size:MIN(frame.size.width, frame.size.height) * 0.36 color:UIColor.whiteColor];
    }];
    return square;
}

// The picture grows inside its own frame. In step with the clock, so a page drawn again goes on from where it was.
- (void)move:(UIView *)cover {
    if (UIAccessibilityIsReduceMotionEnabled()) return;
    static const CFTimeInterval kThere = 7;
    CABasicAnimation *zoom = [CABasicAnimation animationWithKeyPath:@"contentsRect"];
    zoom.fromValue = @(CGRectMake(0, 0, 1, 1));
    zoom.toValue = @(CGRectMake(0.06, 0.06, 0.88, 0.88));
    zoom.duration = kThere;
    zoom.autoreverses = YES;
    zoom.repeatCount = HUGE_VALF;
    zoom.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    zoom.beginTime = floor(CACurrentMediaTime() / (2 * kThere)) * 2 * kThere;
    zoom.removedOnCompletion = NO;   // Spotify goes to the background and comes back
    [cover.layer addAnimation:zoom forKey:@"move"];
}

- (UIView *)cover:(SGPreviewCover)cover at:(CGRect)frame radius:(CGFloat)radius {
    if (cover == SGPreviewCoverMosaic) {
        UIView *square = [self box:UIColor.blackColor at:frame radius:radius];
        CGFloat w = frame.size.width / 2, h = frame.size.height / 2;
        square.clipsToBounds = YES;
        [self in:square draw:^{
            for (NSInteger i = 0; i < 4; i++) [self cover:(SGPreviewCover)i at:CGRectMake(i % 2 * w, i / 2 * h, w, h) radius:0];
        }];
        return square;
    }
    NSString *address = addressOf(cover);
    UIImageView *view = (UIImageView *)[self picture:SGPreviewCachedArtwork(address) at:frame radius:radius];
    view.backgroundColor = colorOf(cover);
    if (view.image) return view;
    __weak UIImageView *weak = view;
    SGPreviewLoadArtwork(address, ^(UIImage *image) { weak.image = image; });
    return view;
}

- (UIView *)playingCoverAt:(CGRect)frame radius:(CGFloat)radius {
    SGShownTrack *track = SGShownTrackNow();
    if (!track.artworkURL) return [self cover:SGPreviewCoverBeauty at:frame radius:radius];
    UIImageView *view = (UIImageView *)[self picture:nil at:frame radius:radius];
    view.backgroundColor = SGColorRGB(0x3A3A3E);
    __weak UIImageView *weak = view;
    SGShownTrackArtwork(track, ^(UIImage *image) { if (image) weak.image = image; });
    return view;
}

- (UIView *)glassAt:(CGRect)frame radius:(CGFloat)radius {
    UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:self.material ? self.material() : SGGlassEffect()];
    glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    glass.layer.cornerRadius = radius;
    glass.layer.cornerCurve = radius * 2 < frame.size.height ? kCACornerCurveContinuous : kCACornerCurveCircular;
    glass.clipsToBounds = YES;
    [self put:glass at:frame];
    glass.contentView.frame = glass.bounds;   // at once, for the parts that are laid out in it by its width
    return glass.contentView;
}

- (UIView *)disc:(NSString *)symbol at:(CGRect)frame size:(CGFloat)size color:(UIColor *)color fill:(UIColor *)fill {
    UIView *disc = fill ? [self box:fill at:frame radius:frame.size.height / 2] : [self glassAt:frame radius:frame.size.height / 2];
    [self in:disc draw:^{ [self symbol:symbol at:(CGRect){CGPointZero, frame.size} size:size color:color]; }];
    return disc;
}

- (UIView *)chip:(NSString *)text at:(CGPoint)origin height:(CGFloat)height fill:(UIColor *)fill ink:(UIColor *)ink {
    CGFloat side = height * 0.4, width = ceil([text sizeWithAttributes:@{NSFontAttributeName: [self font:13 bold:NO]}].width) + 2 * side;
    CGRect frame = CGRectMake(origin.x, origin.y, width, height);
    UIView *chip = fill ? [self box:fill at:frame radius:height / 2] : [self glassAt:frame radius:height / 2];
    [self in:chip draw:^{ [self middle:[self text:text at:CGRectMake(0, 0, width, height) size:13 bold:NO]].textColor = ink; }];
    return chip;
}

// A screen with a speaker in front of it. SF Symbols has no such glyph.
- (void)devicesAt:(CGRect)frame color:(UIColor *)color {
    static UIImage *glyph;
    if (!glyph) glyph = [[[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(23, 21)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.whiteColor set];
        UIBezierPath *screen = [UIBezierPath bezierPath];
        [screen moveToPoint:CGPointMake(10, 2)];
        [screen addLineToPoint:CGPointMake(2, 2)];
        [screen addLineToPoint:CGPointMake(2, 14)];
        [screen addLineToPoint:CGPointMake(8, 14)];
        screen.lineWidth = 2;
        [screen stroke];
        UIRectFill(CGRectMake(5, 17, 3, 3));
        UIBezierPath *speaker = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(12, 2, 10, 18) cornerRadius:1.5];
        speaker.lineWidth = 2;
        [speaker stroke];
        UIBezierPath *cone = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(14.5, 11.5, 5, 5)];
        cone.lineWidth = 1.6;
        [cone stroke];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(15.8, 5.3, 2.4, 2.4)] fill];
    }] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    UIImageView *view = [[UIImageView alloc] initWithImage:glyph];
    view.tintColor = color;
    view.contentMode = UIViewContentModeCenter;
    [self put:view at:frame];
}

@end

#pragma mark - the card

@implementation SGPreviewStage {
    UIView *_card, *_page;
    UIScrollView *_window;
    CGFloat _pending;   // a line asked for before the card had a size, else -1
    NSString *_pendingKey;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _pending = -1;
    _card = [UIView new];
    _card.layer.cornerRadius = kRadius;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.clipsToBounds = YES;
    // A black page on the black settings page has an edge all the same.
    _card.layer.borderWidth = 1;
    _card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.12].CGColor;
    [self addSubview:_card];
    _window = [UIScrollView new];
    _window.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    _window.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _window.bounces = NO;            // at its end, a pull is the settings page's
    _window.scrollsToTop = NO;
    if (@available(iOS 26.0, *)) _window.topEdgeEffect.hidden = _window.bottomEdgeEffect.hidden = YES;
    [_card addSubview:_window];
    _page = [UIView new];
    [_window addSubview:_page];
    self.isAccessibilityElement = YES;   // one picture; the rows under it say the same in words
    self.accessibilityTraits = UIAccessibilityTraitImage;
    self.accessibilityLabel = SGL(@"Preview");
    self.accessibilityIdentifier = @"page-preview";
    return self;
}

- (CGSize)sizeThatFits:(CGSize)size {
    CGFloat screen = self.window.bounds.size.height ?: UIScreen.mainScreen.bounds.size.height;
    CGFloat wide = size.width - self.layoutMargins.left - self.layoutMargins.right;
    CGFloat page = _canvas ? ceil(_canvas.y * MIN(1, wide / SGPreviewPageWidth)) : CGFLOAT_MAX;
    return CGSizeMake(size.width, kAbove + MIN(page, round(MAX(kLeast, MIN(_tallest ?: kTallest, screen * (_tallest ? 0.46 : kShare))))) + kBelow);
}

// A page wider than a phone's is not enlarged past its own size: it stands in the middle.
- (CGFloat)scale { return MIN(1, _window.bounds.size.width / SGPreviewPageWidth); }

- (void)layoutSubviews {
    [super layoutSubviews];
    UIEdgeInsets sides = self.layoutMargins;
    CGRect card = CGRectMake(sides.left, kAbove, MAX(1, self.bounds.size.width - sides.left - sides.right),
                             MAX(1, self.bounds.size.height - kAbove - kBelow));
    BOOL sized = !CGSizeEqualToSize(_card.bounds.size, card.size);
    _card.frame = card;
    if (sized) {
        CGPoint at = _window.contentOffset;
        _window.frame = _card.bounds;
        [self fitPage];
        _window.contentOffset = CGPointMake(0, MIN(at.y, [self most]));
    }
    if (_pending >= 0) [self scrollToY:_pending animated:NO];
    if (_pendingKey) [self scrollTo:_pendingKey animated:NO];
}

- (CGFloat)most { return MAX(0, _window.contentSize.height - _window.bounds.size.height); }

- (void)fitPage {
    CGFloat scale = self.scale, height = MAX(_canvas.y, _window.bounds.size.height / scale);
    _page.transform = CGAffineTransformIdentity;
    _page.bounds = CGRectMake(0, 0, SGPreviewPageWidth, height);
    _page.center = CGPointMake(_window.bounds.size.width / 2, height * scale / 2);
    _page.transform = CGAffineTransformMakeScale(scale, scale);
    _canvas.frame = _page.bounds;
    _window.contentSize = CGSizeMake(_window.bounds.size.width, floor(height * scale));
}

- (void)setBackdrop:(UIView *)backdrop {
    if (backdrop == _backdrop) return;
    [_backdrop removeFromSuperview];
    _backdrop = backdrop;
    if (backdrop) [_page insertSubview:backdrop atIndex:0];
}

- (void)show:(SGPreviewCanvas *)canvas animated:(BOOL)animated {
    void (^swap)(void) = ^{
        [self->_canvas removeFromSuperview];
        self->_canvas = canvas;
        [self->_page addSubview:canvas];
        self->_card.backgroundColor = canvas.pageColor;
        [self fitPage];
    };
    // A crossfade, which Reduce Motion keeps.
    if (animated && self.window) [UIView transitionWithView:_page duration:0.25 options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                                                 animations:swap completion:nil];
    else [UIView performWithoutAnimation:swap];
}

- (void)scrollToY:(CGFloat)y animated:(BOOL)animated {
    _pending = -1;
    _pendingKey = nil;
    if (_window.bounds.size.height <= 0 || !_canvas) {
        _pending = y;
        return;
    }
    CGPoint at = CGPointMake(0, MAX(0, MIN([self most], round(y * self.scale))));
    if (CGPointEqualToPoint(at, _window.contentOffset)) return;
    if (!animated || !self.window || UIAccessibilityIsReduceMotionEnabled()) _window.contentOffset = at;
    else [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionAllowUserInteraction
                          animations:^{ self->_window.contentOffset = at; } completion:nil];
}

// To the middle of the window, and not at all when the part is in it whole.
- (void)scrollTo:(NSString *)key animated:(BOOL)animated {
    if (_window.bounds.size.height <= 0) {
        _pendingKey = key;
        return;
    }
    CGRect part = [_canvas placeOf:key];
    if (CGRectIsNull(part)) return;
    CGFloat scale = self.scale, tall = _window.bounds.size.height / scale, top = _window.contentOffset.y / scale;
    if (CGRectGetMinY(part) >= top + 8 && CGRectGetMaxY(part) <= top + tall - 8) return;
    [self scrollToY:part.size.height > tall ? CGRectGetMinY(part) - 8 : CGRectGetMidY(part) - tall / 2 animated:animated];
}

- (UIView *)partFor:(NSString *)key {
    UIView *part = [_canvas partFor:key];
    return part && part.bounds.size.height * self.scale <= _window.bounds.size.height * kRingMost ? part : nil;
}

- (void)flash { [_window flashScrollIndicators]; }

@end

#pragma mark - the settings page

// One listener for every page with a preview: the settings are written from any thread and often, so it only looks at
// whether such a page is open, and hands the reading of its rows to main once for however many writes come before that.
static atomic_int sg_open;
static atomic_bool sg_asked;
static NSHashTable<SGPreviewPage *> *sg_pages;

@interface SGPreviewPage ()
- (void)readRows;
@end

static void startListening(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sg_pages = [NSHashTable weakObjectsHashTable];
        SGObservePrefs(^{
            if (!atomic_load(&sg_open) || atomic_exchange(&sg_asked, true)) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                atomic_store(&sg_asked, false);
                for (SGPreviewPage *page in sg_pages.allObjects) [page readRows];
            });
        });
    });
}

@implementation SGPreviewPage {
    NSArray<NSString *> *_read;   // what each row read when the page was last drawn
    BOOL _listening;
}

- (NSArray<SGModRow *> *)previewRows {
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    for (SGModSection *section in self.settingsSections) [rows addObjectsFromArray:section.rows];
    return rows;
}

- (NSArray<NSString *> *)readingsOf:(NSArray<SGModRow *> *)rows {
    NSMutableArray<NSString *> *readings = [NSMutableArray array];
    for (SGModRow *row in rows) {
        NSString *reading = @"";
        if (row.key) reading = rowOn(row) ? @"1" : @"0";
        else if (row.segmentIndex) reading = @(row.segmentIndex()).stringValue;
        else if (row.number) reading = @(row.number()).stringValue;
        else if (row.value) reading = row.value() ?: @"";
        [readings addObject:reading];
    }
    if (self.alsoReads) [readings addObject:self.alsoReads()];
    return readings;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _stage = [SGPreviewStage new];
    _stage.tallest = self.tallest;
    _stage.accessibilityLabel = [NSString stringWithFormat:@"%@, %@", SGL(@"Preview"), self.title];
    [self leadWithPreview:_stage below:nil];
    [self redraw:NO];
    [_stage scrollToY:_stage.canvas.opensAt animated:NO];
}

- (void)redraw:(BOOL)animated {
    if (!_stage || !self.drawing) return;
    NSArray<SGModRow *> *rows = [self previewRows];
    _read = [self readingsOf:rows];
    SGPreviewCanvas *canvas = [[SGPreviewCanvas alloc] initWithRows:rows];
    self.drawing(canvas);
    [_stage show:canvas animated:animated];
}

- (void)readRows {
    NSArray<SGModRow *> *rows = [self previewRows];
    NSArray<NSString *> *now = [self readingsOf:rows], *before = _read;
    if ([now isEqualToArray:before]) return;
    SGModRow *changed = nil;
    _read = now;
    if (now.count == before.count) {
        for (NSUInteger i = 0; i < rows.count && !changed; i++) if (![now[i] isEqualToString:before[i]]) changed = rows[i];
    }
    [self rowChanged:changed];
}

- (void)rowChanged:(SGModRow *)row {
    [self redraw:YES];
    NSString *part = row.key ?: row.menuKey ?: row.title;
    if (!part) return;
    [_stage scrollTo:part animated:YES];
    NSInteger picked = row.segmentIndex ? row.segmentIndex() : -1;
    NSString *reading = row.key ? SGL(rowOn(row) ? @"On" : @"Off") : picked >= 0 && picked < (NSInteger)row.segments.count ? SGL(row.segments[(NSUInteger)picked])
                      : row.value ? SGL(row.value() ?: @"") : @"";
    _stage.accessibilityValue = reading.length ? [NSString stringWithFormat:@"%@, %@", SGL(row.title), reading] : SGL(row.title);
    __weak SGPreviewStage *stage = _stage;
    [self ringInPreview:^UIView *{ return [stage partFor:part]; }];
}

- (void)listen:(BOOL)on {
    if (on == _listening) return;
    _listening = on;
    startListening();
    if (on) [sg_pages addObject:self];
    else [sg_pages removeObject:self];
    atomic_fetch_add(&sg_open, on ? 1 : -1);
}

// Another page can have changed what this one shows.
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self redraw:NO];
    [self listen:YES];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [_stage flash];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [self listen:NO];
}

- (void)dealloc {
    if (_listening) atomic_fetch_sub(&sg_open, 1);
}

@end

UIViewController *SGPageWithPreview(NSString *title, NSString *intro, NSArray<SGModSection *> *sections, NSString *footer, SGPreviewDrawing drawing) {
    SGPreviewPage *page = [[SGPreviewPage alloc] initWithTitle:title intro:intro sections:sections footer:footer];
    page.drawing = drawing;
    return page;
}
