#import "SGAppearancePreview.h"
#import "Settings/SGPageStyle.h"
#import "Core/SGCore.h"
#import "Native/Appearance/Appearance.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRGlassLook.h"

@interface SGAppearancePreview : UIView
- (instancetype)initWithRedesign:(BOOL)redesigned;
- (void)reload;
@end

@implementation SGAppearancePreview {
    BOOL _redesigned, _hasSnapshot;
    NSInteger _color, _style;
    BOOL _tint, _touch, _black, _legacy, _reduced;
    UILabel *_heading, *_detail;
    UIView *_scene, *_orb, *_accentSwatch;
    CAGradientLayer *_backdrop;
    UIView *_plainPane;
    UIVisualEffectView *_glassPane;
    UIButton *_sample;
}

- (instancetype)initWithRedesign:(BOOL)redesigned {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _redesigned = redesigned;
    self.accessibilityIdentifier = @"appearance-preview";
    self.backgroundColor = SGCardBackground();
    self.layer.cornerRadius = 24;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;

    _heading = [UILabel new];
    _heading.text = SGL(@"Appearance preview");
    _heading.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    _heading.adjustsFontForContentSizeCategory = YES;
    _heading.textColor = UIColor.whiteColor;
    _heading.numberOfLines = 0;
    _heading.accessibilityTraits |= UIAccessibilityTraitHeader;
    _detail = [UILabel new];
    _detail.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    _detail.adjustsFontForContentSizeCategory = YES;
    _detail.numberOfLines = 0;
    _detail.textColor = SGGrey();
    _detail.accessibilityIdentifier = @"appearance-preview-detail";
    [self addSubview:_heading];
    [self addSubview:_detail];

    _scene = [UIView new];
    _scene.backgroundColor = UIColor.blackColor;
    _scene.layer.cornerRadius = 16;
    _scene.layer.cornerCurve = kCACornerCurveContinuous;
    _scene.clipsToBounds = YES;
    [self addSubview:_scene];
    _backdrop = [CAGradientLayer layer];
    _backdrop.startPoint = CGPointMake(0.1, 0.1);
    _backdrop.endPoint = CGPointMake(0.95, 0.9);
    _backdrop.actions = @{@"colors": NSNull.null, @"bounds": NSNull.null, @"position": NSNull.null};
    [_scene.layer addSublayer:_backdrop];
    // An original, purely decorative shape gives the clear and regular glass something to refract.
    _orb = [UIView new];
    _orb.backgroundColor = [UIColor colorWithRed:0.31 green:0.46 blue:0.85 alpha:1];
    [_scene addSubview:_orb];

    _accentSwatch = [UIView new];
    _accentSwatch.accessibilityIdentifier = @"appearance-preview-accent";
    _accentSwatch.accessibilityLabel = SGL(@"Accent color");
    _accentSwatch.isAccessibilityElement = YES;
    [_scene addSubview:_accentSwatch];

    _plainPane = [UIView new];
    _plainPane.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1];
    _plainPane.clipsToBounds = YES;
    [_scene addSubview:_plainPane];
    _glassPane = [[UIVisualEffectView alloc] initWithEffect:nil];
    _glassPane.accessibilityIdentifier = @"appearance-preview-material";
    [_scene addSubview:_glassPane];
    _sample = [UIButton buttonWithType:UIButtonTypeSystem];
    [_sample setTitle:SGL(@"Add to Queue") forState:UIControlStateNormal];
    _sample.accessibilityLabel = SGL(@"Preview");
    _sample.accessibilityHint = nil;
    _sample.accessibilityIdentifier = @"appearance-preview-touch";
    _sample.userInteractionEnabled = YES;   // only a material demonstration; it performs no action
    _sample.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    _sample.titleLabel.adjustsFontForContentSizeCategory = YES;
    _sample.titleLabel.adjustsFontSizeToFitWidth = YES;
    _sample.titleLabel.minimumScaleFactor = 0.6;
    [_sample setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [_sample setImage:[UIImage systemImageNamed:@"text.badge.plus"] forState:UIControlStateNormal];
    _sample.tintColor = UIColor.whiteColor;
    [self reload];
    return self;
}

- (void)reload {
    NSInteger color = _redesigned ? SGRAccentRGB() : SGAccentRGB(), style = SGRGlassStyle();
    BOOL modern = _redesigned && !SGBelowiOS26();
    BOOL tint = modern && SGFlag(SGRKeyGlassTint, NO);
    BOOL touch = modern && SGFlag(SGRKeyGlassTouch, NO);
    BOOL black = !_redesigned && SGFlag(SGKeyAmoled, NO);
    BOOL legacy = _redesigned && !modern && SGLegacyGlassAvailable() && SGFlag(SGKeyLegacyGlass, NO);
    BOOL reduced = UIAccessibilityIsReduceMotionEnabled();
    if (_hasSnapshot && _color == color && _style == style && _tint == tint && _touch == touch && _black == black && _legacy == legacy && _reduced == reduced) return;
    _hasSnapshot = YES;
    _color = color; _style = style; _tint = tint; _touch = touch; _black = black; _legacy = legacy; _reduced = reduced;

    UIColor *accent = SGColorRGB(color);
    _accentSwatch.backgroundColor = accent;
    _accentSwatch.accessibilityValue = [NSString stringWithFormat:@"#%06lX", (unsigned long)color & 0xFFFFFF];
    UIColor *base = (_redesigned || black) ? UIColor.blackColor : [UIColor colorWithWhite:0.13 alpha:1];
    _backdrop.colors = _redesigned
        ? @[(id)base.CGColor, (id)[accent colorWithAlphaComponent:0.55].CGColor, (id)[UIColor colorWithRed:0.15 green:0.2 blue:0.38 alpha:1].CGColor]
        : @[(id)base.CGColor, (id)base.CGColor];
    _orb.hidden = !_redesigned;
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    UIVisualEffect *effect = nil;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 260000
    if (@available(iOS 26.0, *)) {
        if (modern) {
            UIGlassEffect *glass = [UIGlassEffect effectWithStyle:style == 1 ? UIGlassEffectStyleClear : UIGlassEffectStyleRegular];
            glass.tintColor = tint ? [accent colorWithAlphaComponent:0.2] : nil;
            glass.interactive = touch && !reduced;
            effect = glass;
            _glassPane.cornerConfiguration = UICornerConfiguration.capsuleConfiguration;
            [parts addObject:SGL(style == 1 ? @"Clear" : @"Regular")];
            if (tint) [parts addObject:SGL(@"Tint glass")];
            if (touch) [parts addObject:SGL(reduced ? @"Reduce Motion" : @"Glass reacts to touch")];
        }
    }
#endif
    // Older iOS gets a simple material sample, not the private implementation of the app's legacy approximation.
    if (!effect && legacy) {
        effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark];
        [parts addObject:SGL(@"Liquid Glass")];
    }
    if (!parts.count) [parts addObject:SGL(black ? @"Black background" : @"Accent color")];
    _detail.text = [parts componentsJoinedByString:@" · "];
    _sample.accessibilityHint = touch && !reduced ? SGL(@"Glass reacts to touch") : nil;
    _glassPane.hidden = effect == nil;
    _plainPane.hidden = effect != nil;
    _glassPane.effect = effect;
    // Keep an actual control within the system material. There is intentionally no target/action.
    UIView *content = effect ? _glassPane.contentView : _plainPane;
    if (_sample.superview != content) [content addSubview:_sample];
    [self setNeedsLayout];
}

- (CGFloat)detailHeightForWidth:(CGFloat)width {
    CGFloat current = ceil([_detail sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    if (!_redesigned || SGBelowiOS26()) return current;
    // Keep the header height stable while a glass option adds another item to the detail line. Size against the
    // longest possible translated combination at the current Dynamic Type size, not a hard-coded line count.
    CGFloat reserved = current;
    for (NSString *style in @[@"Regular", @"Clear"]) {
        NSString *longest = [@[SGL(style), SGL(@"Tint glass"), SGL(@"Glass reacts to touch")] componentsJoinedByString:@" · "];
        CGRect measured = [longest boundingRectWithSize:CGSizeMake(width, CGFLOAT_MAX)
                                                 options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                              attributes:@{NSFontAttributeName: _detail.font} context:nil];
        reserved = MAX(reserved, ceil(measured.size.height));
    }
    return reserved;
}

- (CGSize)sizeThatFits:(CGSize)size {
    CGFloat width = MAX(1, size.width - 32);
    CGFloat header = ceil([_heading sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    CGFloat detail = [self detailHeightForWidth:width];
    return CGSizeMake(size.width, 16 + header + 4 + detail + 12 + MAX(88, _sample.titleLabel.font.lineHeight + 40) + 16);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = MAX(1, self.bounds.size.width - 32);
    CGFloat header = ceil([_heading sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    CGFloat detail = [self detailHeightForWidth:width];
    _heading.frame = CGRectMake(16, 16, width, header);
    _detail.frame = CGRectMake(16, CGRectGetMaxY(_heading.frame) + 4, width, detail);
    CGFloat top = CGRectGetMaxY(_detail.frame) + 12, height = MAX(1, self.bounds.size.height - top - 16);
    _scene.frame = CGRectMake(16, top, width, height);
    _backdrop.frame = _scene.bounds;
    BOOL mirrored = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGRect orb = CGRectMake(width * 0.58, -height * 0.34, height * 1.65, height * 1.65);
    if (mirrored) orb.origin.x = width - CGRectGetMaxX(orb);
    _orb.frame = orb;
    _orb.layer.cornerRadius = _orb.bounds.size.height / 2;
    CGFloat swatch = MIN(36, width * 0.20);
    _accentSwatch.frame = CGRectMake(mirrored ? width - 12 - swatch : 12, floor((height - swatch) / 2), swatch, swatch);
    _accentSwatch.layer.cornerRadius = swatch / 2;
    CGFloat paneWidth = MAX(1, width - swatch - 36);
    CGFloat paneHeight = MIN(height - 12, MAX(44, _sample.titleLabel.font.lineHeight + 22));
    CGRect pane = CGRectMake(mirrored ? 12 : 24 + swatch, floor((height - paneHeight) / 2), paneWidth, paneHeight);
    _glassPane.frame = _plainPane.frame = pane;
    _plainPane.layer.cornerRadius = paneHeight / 2;
    _glassPane.layer.cornerRadius = paneHeight / 2;
    _sample.frame = _sample.superview.bounds;
}
@end

@interface SGAppearancePreviewPage : SGModPage
@property (nonatomic) BOOL redesigned;
@property (nonatomic, strong) SGAppearancePreview *appearancePreview;
@end

@implementation SGAppearancePreviewPage
- (void)viewDidLoad {
    [super viewDidLoad];
    self.appearancePreview = [[SGAppearancePreview alloc] initWithRedesign:self.redesigned];
    [self leadWithPreview:self.appearancePreview below:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(defaultsChanged:) name:NSUserDefaultsDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(defaultsChanged:) name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
}
- (void)defaultsChanged:(NSNotification *)note {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        SGAppearancePreviewPage *page = weakSelf;
        if (!page.isViewLoaded || !page.view.window) return;
        [page.appearancePreview reload];
        [page.view setNeedsLayout];
    });
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.appearancePreview reload];
}
- (void)readValues {
    [super readValues];
    [self.appearancePreview reload];
}
- (CGFloat)layOutHeaderForWidth:(CGFloat)width {
    UIEdgeInsets margins = self.tableView.layoutMargins;
    CGFloat inner = MAX(1, width - margins.left - margins.right);
    CGFloat height = [self.appearancePreview sizeThatFits:CGSizeMake(inner, CGFLOAT_MAX)].height;
    self.appearancePreview.frame = CGRectMake(margins.left, 0, inner, height);
    return height;
}
@end

SGModPage *SGAppearancePageWithPreview(BOOL redesigned, NSArray<SGModSection *> *sections) {
    SGAppearancePreviewPage *page = [[SGAppearancePreviewPage alloc] initWithTitle:@"Appearance" intro:SGRestartNote sections:sections footer:nil];
    page.redesigned = redesigned;
    return page;
}
