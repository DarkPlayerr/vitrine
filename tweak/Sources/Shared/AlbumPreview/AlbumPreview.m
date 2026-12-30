#import "AlbumPreview.h"
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"

typedef NS_ENUM(NSInteger, SGAlbumContext) { SGAlbumHeader, SGAlbumTracks, SGAlbumRelated };

static BOOL shown(SGModRow *row) {
    return row && (SGFlag(row.key, row.defaultOn) != row.inverted);
}
static SGAlbumContext contextForRole(SGAlbumPreviewRole role) {
    if (role == SGAlbumPreviewRelated) return SGAlbumRelated;
    if (role == SGAlbumPreviewNumbers || role == SGAlbumPreviewCounts || role == SGAlbumPreviewArtists) return SGAlbumTracks;
    return SGAlbumHeader;
}
static UILabel *text(NSString *value, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *label = [UILabel new];
    label.text = value;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.72;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.isAccessibilityElement = NO;
    return label;
}
static UIStackView *stack(NSArray<UIView *> *views, UILayoutConstraintAxis axis, CGFloat spacing) {
    UIStackView *result = [[UIStackView alloc] initWithArrangedSubviews:views];
    result.axis = axis;
    result.spacing = spacing;
    result.alignment = axis == UILayoutConstraintAxisHorizontal ? UIStackViewAlignmentCenter : UIStackViewAlignmentFill;
    return result;
}
static void height(UIView *view, CGFloat h) { [view.heightAnchor constraintEqualToConstant:h].active = YES; }
static void width(UIView *view, CGFloat w) { [view.widthAnchor constraintEqualToConstant:w].active = YES; }
static UIColor *soft(void) { return [UIColor colorWithWhite:1 alpha:0.65]; }
static UIColor *surface(void) { return [UIColor colorWithWhite:1 alpha:0.085]; }
static UIImageView *icon(NSString *name, UIColor *color, CGFloat side) {
    UIImageView *view = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name]];
    view.tintColor = color; view.contentMode = UIViewContentModeScaleAspectFit;
    width(view, side); height(view, side); return view;
}
static UIView *pill(NSString *name, NSString *symbol, BOOL filled, BOOL redesigned) {
    UIColor *ink = filled ? UIColor.blackColor : UIColor.whiteColor;
    UIStackView *v = stack(@[icon(symbol, ink, 15), text(name, 13, UIFontWeightSemibold, ink)], UILayoutConstraintAxisHorizontal, 6);
    v.layoutMargins = UIEdgeInsetsMake(5, 10, 5, 10);
    v.layoutMarginsRelativeArrangement = YES;
    v.backgroundColor = filled ? (redesigned ? UIColor.whiteColor : SGColorRGB(0x1ED760)) : surface();
    v.layer.cornerRadius = 14; height(v, 28); return v;
}

// Original, synthetic illustration, no album artwork or video lookup.
@interface SGAlbumSampleArt : UIView
@property (nonatomic) BOOL motion;
@end
@implementation SGAlbumSampleArt {
    CAGradientLayer *_sky;
    UIImageView *_mark;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.layer.cornerRadius = 10; self.layer.cornerCurve = kCACornerCurveContinuous; self.clipsToBounds = YES;
    _sky = [CAGradientLayer layer];
    _sky.colors = @[(id)SGColorRGB(0xAE728B).CGColor, (id)SGColorRGB(0x514073).CGColor, (id)SGColorRGB(0x202642).CGColor];
    _sky.startPoint = CGPointMake(0.1, 0); _sky.endPoint = CGPointMake(0.9, 1);
    [self.layer addSublayer:_sky];
    _mark = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"sun.max.fill"]];
    _mark.tintColor = [UIColor colorWithWhite:1 alpha:0.85];
    _mark.contentMode = UIViewContentModeScaleAspectFit; [self addSubview:_mark];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews]; _sky.frame = self.bounds; _mark.frame = CGRectInset(self.bounds, self.bounds.size.width * 0.21, self.bounds.size.height * 0.21);
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [_sky removeAllAnimations];
    if (!self.window || !_motion || UIAccessibilityIsReduceMotionEnabled() || NSProcessInfo.processInfo.lowPowerModeEnabled) return;
    // A single, modest demonstration of motion, never a fetched cover or endless animation.
    CABasicAnimation *shift = [CABasicAnimation animationWithKeyPath:@"startPoint"];
    shift.fromValue = [NSValue valueWithCGPoint:CGPointMake(0.9, 0)]; shift.toValue = [NSValue valueWithCGPoint:_sky.startPoint];
    shift.duration = 0.85; shift.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_sky addAnimation:shift forKey:@"preview"];
}
@end

@interface SGAlbumPreviewView : UIView
- (instancetype)initWithRedesigned:(BOOL)redesigned rows:(NSArray<SGModRow *> *)rows roles:(NSDictionary<NSString *, NSNumber *> *)roles;
- (void)refreshFocus:(SGModRow *)row;
- (UIView *)focusedPart;
@end
@implementation SGAlbumPreviewView {
    BOOL _redesigned;
    NSArray<SGModRow *> *_rows;
    NSDictionary<NSString *, NSNumber *> *_roles;
    UISegmentedControl *_contexts;
    UIView *_card;
    UIStackView *_body;
    UILabel *_status;
    SGAlbumContext _context;
    SGModRow *_focus;
    NSMutableDictionary<NSString *, UIView *> *_parts;
}
- (instancetype)initWithRedesigned:(BOOL)redesigned rows:(NSArray<SGModRow *> *)rows roles:(NSDictionary<NSString *, NSNumber *> *)roles {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _redesigned = redesigned; _rows = rows; _roles = roles;
    self.accessibilityIdentifier = @"album-preview";
    NSArray *names = redesigned ? @[SGL(@"Header"), SGL(@"Tracks"), SGL(@"On the page")] : @[SGL(@"Header"), SGL(@"On the page")];
    _contexts = [[UISegmentedControl alloc] initWithItems:names];
    _contexts.selectedSegmentIndex = 0; _contexts.accessibilityLabel = SGL(@"Album preview");
    _contexts.accessibilityIdentifier = @"album-preview-context";
    [_contexts addTarget:self action:@selector(contextChanged) forControlEvents:UIControlEventValueChanged];
    [self addSubview:_contexts];
    _card = [UIView new]; _card.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _card.layer.cornerRadius = 22; _card.layer.cornerCurve = kCACornerCurveContinuous; _card.clipsToBounds = YES;
    _card.isAccessibilityElement = YES; _card.accessibilityTraits = UIAccessibilityTraitImage;
    _card.accessibilityLabel = SGL(@"Album preview"); _card.accessibilityIdentifier = @"album-preview-card";
    [self addSubview:_card];
    [self refreshFocus:nil]; return self;
}
- (CGSize)sizeThatFits:(CGSize)size { return CGSizeMake(size.width, 272); }
- (void)layoutSubviews {
    [super layoutSubviews];
    UIEdgeInsets margin = self.layoutMargins;
    CGFloat w = MAX(1, self.bounds.size.width - margin.left - margin.right);
    _contexts.frame = CGRectMake(margin.left, 5, w, 32);
    _card.frame = CGRectMake(margin.left, 45, w, MAX(1, self.bounds.size.height - 51));
}
- (SGModRow *)rowForRole:(SGAlbumPreviewRole)role {
    for (SGModRow *row in _rows) if ([_roles[row.key] isEqual:@(role)]) return row;
    return nil;
}
- (BOOL)shows:(SGAlbumPreviewRole)role { return shown([self rowForRole:role]); }
- (void)remember:(UIView *)view role:(SGAlbumPreviewRole)role {
    SGModRow *row = [self rowForRole:role];
    if (row.key) {
        UIView *old = _parts[row.key];
        if (old != view && [old.accessibilityIdentifier isEqualToString:row.key]) old.accessibilityIdentifier = nil;
        _parts[row.key] = view; view.accessibilityIdentifier = row.key;
    }
}
- (void)contextChanged {
    _context = _contexts.selectedSegmentIndex == 0 ? SGAlbumHeader : (_redesigned && _contexts.selectedSegmentIndex == 1 ? SGAlbumTracks : SGAlbumRelated);
    _focus = nil; [self refreshFocus:nil];
}
- (UIView *)header {
    SGAlbumSampleArt *art = [SGAlbumSampleArt new]; width(art, 82); height(art, 82);
    art.motion = _redesigned && [self shows:SGAlbumPreviewMotion]; [self remember:art role:SGAlbumPreviewMotion];
    UILabel *title = text(@"Blue Hour", 20, UIFontWeightBold, UIColor.whiteColor);
    UILabel *artist = text(@"Nova  ·  2026", 13, UIFontWeightMedium, soft());
    UIStackView *buttons = stack(@[pill(SGL(@"Play"), @"play.fill", YES, _redesigned), pill(SGL(@"Shuffle"), @"shuffle", NO, _redesigned)], UILayoutConstraintAxisHorizontal, 6);
    buttons.distribution = UIStackViewDistributionFillEqually;
    UIStackView *info = stack(@[title, artist, buttons], UILayoutConstraintAxisVertical, 5);
    UIStackView *top = stack(@[art, info], UILayoutConstraintAxisHorizontal, 11);
    [self remember:top role:SGAlbumPreviewBackdrop];
    NSMutableArray *below = [NSMutableArray arrayWithObject:top];
    if (_redesigned) {
        SGAlbumPreviewRole roles[] = {SGAlbumPreviewMotion, SGAlbumPreviewRestingMotion, SGAlbumPreviewLowData};
        NSArray *icons = @[@"waveform.path", @"house", @"arrow.down.circle"];
        NSArray *captions = @[SGL(@"Cover"), SGL(@"Home"), SGL(@"Download")];
        NSMutableArray *indicators = [NSMutableArray array];
        for (NSUInteger i = 0; i < 3; i++) {
            BOOL on = [self shows:roles[i]];
            UIView *glyph = icon(icons[i], on ? UIColor.whiteColor : [soft() colorWithAlphaComponent:0.45], 15);
            UILabel *state = text(SGL(on ? @"On" : @"Off"), 12, UIFontWeightSemibold, on ? UIColor.whiteColor : soft());
            UIStackView *value = stack(@[glyph, state], UILayoutConstraintAxisHorizontal, 5);
            UILabel *caption = text(captions[i], 11, UIFontWeightRegular, soft());
            caption.textAlignment = NSTextAlignmentCenter;
            UIStackView *entry = stack(@[value, caption], UILayoutConstraintAxisVertical, 0);
            entry.alignment = UIStackViewAlignmentCenter;
            [self remember:entry role:roles[i]];
            [indicators addObject:entry];
        }
        UIStackView *indicatorRow = stack(indicators, UILayoutConstraintAxisHorizontal, 8);
        indicatorRow.distribution = UIStackViewDistributionFillEqually; height(indicatorRow, 32);
        [below addObject:indicatorRow];
        if ([self shows:SGAlbumPreviewNotes]) {
            UIStackView *note = stack(@[icon(@"text.alignleft", soft(), 15), text(SGL(@"Album notes"), 13, UIFontWeightSemibold, UIColor.whiteColor)], UILayoutConstraintAxisHorizontal, 6);
            note.layoutMarginsRelativeArrangement = YES; note.layoutMargins = UIEdgeInsetsMake(5, 8, 5, 8);
            note.backgroundColor = surface(); note.layer.cornerRadius = 8; height(note, 28); [self remember:note role:SGAlbumPreviewNotes];
            [below addObject:note];
        }
    } else {
        SGAlbumPreviewRole roles[] = {SGAlbumPreviewExplore, SGAlbumPreviewAdd, SGAlbumPreviewDownload, SGAlbumPreviewMore};
        NSArray *icons = @[@"play.rectangle", @"plus.circle", @"arrow.down.circle", @"ellipsis"];
        NSMutableArray *items = [NSMutableArray array];
        for (NSUInteger i = 0; i < 4; i++) if ([self shows:roles[i]]) {
            UIView *v = icon(icons[i], UIColor.whiteColor, 24); [self remember:v role:roles[i]]; [items addObject:v];
        }
        [items addObject:[UIView new]];
        UIStackView *actions = stack(items, UILayoutConstraintAxisHorizontal, 18); height(actions, 32);
        [below addObject:actions];
    }
    return stack(below, UILayoutConstraintAxisVertical, 9);
}
- (UIView *)tracks {
    NSMutableArray *list = [NSMutableArray array];
    NSArray *titles = @[@"Dawn", @"Afterglow", @"Nightfall"];
    NSArray *counts = @[@1248, @892, @591];
    for (NSUInteger i = 0; i < titles.count; i++) {
        NSMutableArray *row = [NSMutableArray array];
        if ([self shows:SGAlbumPreviewNumbers]) {
            UILabel *number = text([NSString stringWithFormat:@"%lu", (unsigned long)i + 1], 13, UIFontWeightRegular, soft());
            number.textAlignment = NSTextAlignmentCenter; width(number, 19);
            if (i == 0) [self remember:number role:SGAlbumPreviewNumbers]; [row addObject:number];
        }
        UILabel *title = text(titles[i], 15, UIFontWeightSemibold, UIColor.whiteColor);
        NSMutableArray *labels = [NSMutableArray arrayWithObject:title];
        NSMutableArray<NSString *> *parts = [NSMutableArray array];
        if ([self shows:SGAlbumPreviewArtists] || i == 1) [parts addObject:i == 1 ? @"Nova, Sol" : @"Nova"];
        if ([self shows:SGAlbumPreviewCounts]) [parts addObject:[NSNumberFormatter localizedStringFromNumber:counts[i] numberStyle:NSNumberFormatterDecimalStyle]];
        if (parts.count) {
            UILabel *detail = text([parts componentsJoinedByString:@"  ·  "], 12, UIFontWeightRegular, soft());
            if (i == 0) { [self remember:detail role:SGAlbumPreviewCounts]; [self remember:detail role:SGAlbumPreviewArtists]; }
            [labels addObject:detail];
        }
        [row addObject:stack(labels, UILayoutConstraintAxisVertical, 2)];
        [row addObject:icon(@"ellipsis", soft(), 17)];
        UIStackView *line = stack(row, UILayoutConstraintAxisHorizontal, 9); height(line, 46);
        [list addObject:line];
        if (i < titles.count - 1) { UIView *separator = [UIView new]; separator.backgroundColor = surface(); height(separator, 0.5); [list addObject:separator]; }
    }
    return stack(list, UILayoutConstraintAxisVertical, 2);
}
- (UIView *)related {
    NSArray *icons = @[@"square.stack.fill", @"play.rectangle", @"calendar", @"bag", @"music.note.list", @"ellipsis"];
    NSMutableArray *list = [NSMutableArray array];
    NSUInteger index = 0;
    for (SGModRow *row in _rows) {
        if (![_roles[row.key] isEqual:@(SGAlbumPreviewRelated)]) continue;
        NSString *glyph = icons[MIN(index++, icons.count - 1)];
        if (!shown(row)) continue;
        UIStackView *line = stack(@[icon(glyph, soft(), 15), text(SGL(row.title), 13, UIFontWeightSemibold, UIColor.whiteColor)], UILayoutConstraintAxisHorizontal, 10);
        line.layoutMarginsRelativeArrangement = YES; line.layoutMargins = UIEdgeInsetsMake(2, 8, 2, 8);
        line.backgroundColor = surface(); line.layer.cornerRadius = 6; height(line, 23);
        line.accessibilityIdentifier = row.key; _parts[row.key] = line; [list addObject:line];
    }
    if (!list.count) {
        UIView *empty = stack(@[icon(@"rectangle.dashed", soft(), 32), text(SGL(@"None"), 14, UIFontWeightMedium, soft())], UILayoutConstraintAxisHorizontal, 10);
        height(empty, 48); [list addObject:empty];
    }
    return stack(list, UILayoutConstraintAxisVertical, 5);
}
- (void)refreshFocus:(SGModRow *)row {
    if (row && _roles[row.key]) {
        _focus = row; _context = contextForRole([_roles[row.key] integerValue]);
        _contexts.selectedSegmentIndex = _context == SGAlbumHeader ? 0 : _context == SGAlbumTracks ? 1 : (_redesigned ? 2 : 1);
    }
    [_body removeFromSuperview]; _parts = [NSMutableDictionary dictionary];
    BOOL artBackground = _context == SGAlbumHeader && (_redesigned || [self shows:SGAlbumPreviewBackdrop]);
    _card.backgroundColor = artBackground ? SGColorRGB(0x40344E) : SGColorRGB(0x242427);
    UIView *content = _context == SGAlbumHeader ? [self header] : _context == SGAlbumTracks ? [self tracks] : [self related];
    // Reserve room for the context and status, even when the last visible row disappears.
    UIView *filler = [UIView new];
    [filler setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
    NSString *status = _focus ? [NSString stringWithFormat:@"%@  ·  %@", SGL(_focus.title), SGL(shown(_focus) ? @"On" : @"Off")] : SGL(@"Album preview");
    _status = text(status, 12, UIFontWeightMedium, soft()); height(_status, 23);
    _status.accessibilityIdentifier = @"album-preview-status";
    _body = stack(@[content, filler, _status], UILayoutConstraintAxisVertical, 5); _body.translatesAutoresizingMaskIntoConstraints = NO;
    [_card addSubview:_body];
    [NSLayoutConstraint activateConstraints:@[
        [_body.topAnchor constraintEqualToAnchor:_card.topAnchor constant:12],
        [_body.bottomAnchor constraintEqualToAnchor:_card.bottomAnchor constant:-6],
        [_body.leadingAnchor constraintEqualToAnchor:_card.leadingAnchor constant:12],
        [_body.trailingAnchor constraintEqualToAnchor:_card.trailingAnchor constant:-12]
    ]];
    NSMutableArray *states = [NSMutableArray array];
    for (SGModRow *r in _rows) if (_roles[r.key] && contextForRole([_roles[r.key] integerValue]) == _context)
        [states addObject:[NSString stringWithFormat:@"%@: %@", SGL(r.title), SGL(shown(r) ? @"On" : @"Off")]];
    _card.accessibilityValue = [states componentsJoinedByString:@"; "];
}
- (UIView *)focusedPart { return _focus ? _parts[_focus.key] ?: _status : nil; }
@end

@interface SGAlbumPreviewPage : SGModPage
@property (nonatomic) BOOL redesigned;
@property (nonatomic, copy) NSDictionary<NSString *, NSNumber *> *roles;
@property (nonatomic, strong) SGAlbumPreviewView *albumPreview;
@end
@implementation SGAlbumPreviewPage
- (void)viewDidLoad {
    [super viewDidLoad];
    NSMutableArray *rows = [NSMutableArray array];
    for (SGModSection *section in self.settingsSections) [rows addObjectsFromArray:section.rows];
    self.albumPreview = [[SGAlbumPreviewView alloc] initWithRedesigned:self.redesigned rows:rows roles:self.roles];
    [self leadWithPreview:self.albumPreview below:@[]];
    __weak typeof(self) weak = self;
    for (SGModRow *row in rows) {
        if (!self.roles[row.key]) continue;
        void (^previous)(BOOL) = row.changed;
        __weak SGModRow *weakRow = row;
        row.changed = ^(BOOL on) {
            if (previous) previous(on);
            SGAlbumPreviewPage *page = weak;
            [page.albumPreview refreshFocus:weakRow];
            if (!UIAccessibilityIsReduceMotionEnabled()) [page ringInPreview:^UIView *{ return weak.albumPreview.focusedPart; }];
        };
    }
}
- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self.albumPreview refreshFocus:nil]; }
@end

UIViewController *SGAlbumPreviewSettings(BOOL redesigned, NSString *intro,
    NSArray<SGModSection *> *sections, NSDictionary<NSString *, NSNumber *> *roles) {
    SGAlbumPreviewPage *page = [[SGAlbumPreviewPage alloc] initWithTitle:@"Albums" intro:intro sections:sections footer:nil];
    page.redesigned = redesigned; page.roles = roles; return page;
}
