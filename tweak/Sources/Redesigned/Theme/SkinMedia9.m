// Media 9: the blue skinned media player of the early two thousands in its window, with tabs down the side, the
// visualization on a black stage and the pale glass shelf of controls under it.
#import "SkinStyles.h"
#import "Core/SGCore.h"
#import "Redesigned/Player/Player.h"

static const uint32_t kInk = 0x2b3a6e;

#define kAqua SGRStops({0, 0xffffff, 1}, {0.42, 0xe6f3fc, 1}, {0.52, 0xc4def4, 1}, {0.86, 0xd6eefb, 1}, {1, 0xf4fcff, 1})

static void flat(CGContextRef context, CGRect r, uint32_t color, CGFloat alpha) {
    CGContextSetFillColorWithColor(context, SGRHex(color, alpha).CGColor);
    CGContextFillRect(context, r);
}

static void path(CGContextRef context, NSString *d, uint32_t fill, uint32_t stroke, CGFloat alpha, CGFloat width) {
    CGPathRef made = SGRPathMake(d);
    if (fill) SGRFill(context, made, SGRHex(fill, alpha));
    if (stroke) SGRStroke(context, made, SGRHex(stroke, alpha), width);
    CGPathRelease(made);
}

static void aqua(CGContextRef context, CGFloat x, CGFloat y, CGFloat r) {
    CGPathRef well = CGPathCreateWithEllipseInRect(CGRectMake(x - r - 3, y - r - 3, 2 * r + 6, 2 * r + 6), NULL);
    SGRShade(context, well, CGPointMake(x, y - r - 3), CGPointMake(x, y + r + 3), SGRStops({0, 0x8593bd, 1}, {1, 0xffffff, 1}));
    CGPathRelease(well);
    SGRDot(context, x, y, r + 1, SGRHex(0x7382ac, 1));
    CGPathRef ball = CGPathCreateWithEllipseInRect(CGRectMake(x - r, y - r, 2 * r, 2 * r), NULL);
    SGRShade(context, ball, CGPointMake(x, y - r), CGPointMake(x, y + r), kAqua);
    CGPathRelease(ball);
    CGPathRef shine = CGPathCreateWithEllipseInRect(CGRectMake(x - r * 0.66, y - r * 0.83, r * 1.32, r * 0.76), NULL);
    SGRShade(context, shine, CGPointMake(x, y - r * 0.85), CGPointMake(x, y), SGRStops({0, 0xffffff, 1}, {1, 0xffffff, 0.2}));
    CGPathRelease(shine);
}

static void aquaPill(CGContextRef context, CGRect r) {
    CGFloat round = r.size.height / 2;
    SGRShadeBox(context, r, round, kAqua);
    SGREdge(context, CGRectInset(r, 0.5, 0.5), round, SGRHex(0x7382ac, 1), 1);
    SGREdge(context, CGRectInset(r, 1.5, 1.5), round, SGRHex(0xffffff, 0.9), 1);
}

static void captionButton(CGContextRef context, CGFloat x, CGFloat y, BOOL red) {
    CGRect r = CGRectMake(x, y, 34, 31);
    if (red) SGRShadeBox(context, r, 5, SGRStops({0, 0xf3b29c, 1}, {0.3, 0xe86f48, 1}, {0.7, 0xd24a1e, 1}, {1, 0xa8290a, 1}));
    else SGRShadeBox(context, r, 5, SGRStops({0, 0x9dc0fc, 1}, {0.3, 0x4d82ee, 1}, {0.7, 0x2a60dd, 1}, {1, 0x1a43ae, 1}));
    SGRBox(context, CGRectMake(x + 3, y + 2, 28, 11), 4, SGRHex(0xffffff, 0.2));
    SGREdge(context, CGRectInset(r, 0.5, 0.5), 5, UIColor.whiteColor, 1.2);
}

static void paneIcon(CGContextRef context, CGFloat x, CGFloat y, int kind) {
    CGRect r = CGRectMake(x - 9, y - 9, 18, 18);
    SGRShadeBox(context, r, 2, SGRStops({0, 0x8d93a8, 1}, {1, 0x4b5068, 1}));
    SGREdge(context, CGRectInset(r, 0.5, 0.5), 2, SGRHex(0xc9cddd, 1), 1);
    CGContextSetStrokeColorWithColor(context, UIColor.whiteColor.CGColor);
    CGContextSetLineWidth(context, 1);
    if (kind == 2) {
        CGContextStrokeRect(context, CGRectMake(x - 4.5, y - 5.5, 9, 11));
        SGRTriangle(context, x, y, 5, 1, UIColor.whiteColor);
        return;
    }
    CGContextStrokeRect(context, CGRectMake(x - 5.5, y - 4.5, 11, 9));
    if (kind == 0) flat(context, CGRectMake(x + 1, y - 4, 1.5, 9), 0xffffff, 1);
    else path(context, [NSString stringWithFormat:@"M%f %f L%f %f L%f %f M%f %f L%f %f", x - 2, y + 2, x + 3, y - 2, x, y - 2, x + 3, y - 2, x + 3, y + 1], 0, 0xffffff, 1, 1);
}

static void arrowKey(CGContextRef context, CGFloat x, CGFloat y, int way) {
    CGPathRef ball = CGPathCreateWithEllipseInRect(CGRectMake(x - 9, y - 9, 18, 18), NULL);
    SGRShade(context, ball, CGPointMake(x, y - 9), CGPointMake(x, y + 9), SGRStops({0, 0xa9a9b4, 1}, {1, 0x4c4c5a, 1}));
    SGRStroke(context, ball, SGRHex(0xffffff, 0.45), 1);
    CGPathRelease(ball);
    SGRTriangle(context, x + way, y, 7, way, UIColor.whiteColor);
}

// Where the page's parts are for one height of it.
typedef struct {
    CGFloat top, less, height;
    CGFloat stageX, stageW, visH;   // the black stage and the picture on it
    CGFloat bar, header;            // the middle of the picture's control bar, and the title strip under it
    CGFloat tab, step;              // the first side tab and how far apart they are
} SGRNine;

static SGRNine measure(CGFloat top, CGFloat less, CGFloat height, BOOL max) {
    SGRNine m = {top, less, height};
    m.stageX = max ? 14 : 114;
    m.stageW = 430 - m.stageX;
    m.visH = (max ? 444 : 384) - less - top;
    m.bar = 204 + top + m.visH + 18;
    m.header = m.bar + 14;
    m.tab = 198 + top;
    m.step = MIN(63, ((624 - less) - m.tab - 40) / 6);
    return m;
}

@implementation SGRSkinMedia9 {
    SGRSkinButton *_minimize, *_maximize, *_restore, *_handle, *_pane, *_back, *_forward, *_full, *_list;
    SGRSkinButton *_tabQueue, *_rewind, *_onward, *_picture;
    UIButton *_chooser, *_styles;
    NSArray<UIButton *> *_menus;
}

- (void)build {
    [super build];
    UIColor *white = UIColor.whiteColor;
    self.title.textColor = white;
    self.artist.textColor = SGRHex(0xe4e8ff, 1);
    self.elapsed.textColor = SGRHex(0x35e035, 1);
    self.remaining.alpha = 0;
    for (UILabel *line in self.lines) line.textColor = white;
    self.lines[1].textColor = SGRHex(0x7dff7d, 1);

    for (SGRSkinButton *button in @[self.close, self.more, self.previous, self.play, self.next, self.like, self.lyrics, self.device, self.queue]) [self bare:button];
    _minimize = [self spot:SGL(@"Minimize") tap:^(SGRSkinRetro *skin) { [skin fire:@"now-playing-minimize-button"]; }];
    void (^toggle)(SGRSkinRetro *) = ^(SGRSkinRetro *skin) { [skin toggleMaximized]; };
    _maximize = [self spot:SGL(@"Full screen") tap:toggle];
    _restore = [self spot:SGL(@"Full screen") tap:toggle];
    _handle = [self spot:SGL(@"Full screen") tap:toggle];
    _pane = [self spot:SGL(@"Full screen") tap:toggle];
    _full = [self spot:SGL(@"Full screen") tap:toggle];
    _back = [self spot:SGL(@"Previous visualization") tap:^(SGRSkinRetro *skin) { [skin pickVisualization:skin.pick - 1]; }];
    _forward = [self spot:SGL(@"Next visualization") tap:^(SGRSkinRetro *skin) { [skin pickVisualization:skin.pick + 1]; }];
    _picture = [self spot:SGL(@"Visualizer") tap:^(SGRSkinRetro *skin) { [skin pickVisualization:skin.pick + 1]; }];
    _picture.pressColor = nil;
    void (^queue)(SGRSkinRetro *) = ^(SGRSkinRetro *skin) { [skin fire:@"QueueButtonNowPlaying"]; };
    _list = [self spot:SGL(@"Queue") tap:queue];
    _tabQueue = [self spot:SGL(@"Queue") tap:queue];
    _rewind = [self spot:SGL(@"Back 10 seconds") tap:^(SGRSkinRetro *skin) { [skin seekBy:-10]; }];
    _onward = [self spot:SGL(@"Forward 10 seconds") tap:^(SGRSkinRetro *skin) { [skin seekBy:10]; }];
    _chooser = [self menu:SGL(@"Player style") items:^(SGRSkinRetro *skin) { return [skin styleItems]; }];
    _styles = [self menu:SGL(@"Player style") items:^(SGRSkinRetro *skin) { return [skin styleItems]; }];
    _menus = [self menuBar];
    [self addVolume:SGRHex(0x23bd23, 1) empty:SGRHex(0x98a7d2, 1)];

    SGRSkinProgress *progress = self.progress;
    progress.markColor = SGRHex(kInk, 1);
    progress.markAlpha = 0.35;
    progress.markContrastAlpha = 0.6;
    [self visualizations:@[@(SGRVisWater), @(SGRVisVortex), @(SGRVisWaves), @(SGRVisBars)] key:@"spotifyglass.redesign.player.vis9"];
}

// File, View, Play, Tools and Help, each a menu of what the player can do.
- (NSArray<UIButton *> *)menuBar {
    UIButton *file = [self menu:SGL(@"File") items:^(SGRSkinRetro *skin) {
        return @[[skin item:SGL(@"Add to Library") on:skin.liked tap:^(SGRSkinRetro *s) { [s fire:@"Components.UI.AddToButton"]; }],
                 [skin item:SGL(@"Minimize") on:NO tap:^(SGRSkinRetro *s) { [s fire:@"now-playing-minimize-button"]; }]];
    }];
    UIButton *view = [self menu:SGL(@"View") items:^(SGRSkinRetro *skin) {
        NSArray<NSString *> *names = @[@"Ambience : Water", @"Battery : Spiral", @"Bars and Waves : Ocean", @"Bars and Waves : Bars"];
        NSMutableArray<UIMenuElement *> *items = [NSMutableArray array];
        for (NSInteger i = 0; i < (NSInteger)names.count; i++) {
            [items addObject:[skin item:names[(NSUInteger)i] on:i == skin.pick tap:^(SGRSkinRetro *s) { [s pickVisualization:i]; }]];
        }
        [items addObject:[skin item:SGL(@"Full screen") on:skin.maximized tap:^(SGRSkinRetro *s) { [s toggleMaximized]; }]];
        return (NSArray<UIMenuElement *> *)items;
    }];
    UIButton *play = [self menu:SGL(@"Play") items:^(SGRSkinRetro *skin) {
        return @[[skin item:SGL(@"Shuffle") on:skin.shuffling tap:^(SGRSkinRetro *s) { [s fire:@"Components.UI.ShuffleButton"]; }],
                 [skin item:SGL(@"Repeat") on:skin.repeating tap:^(SGRSkinRetro *s) { [s fire:@"Nowplaying-RepeatButton"]; }]];
    }];
    UIButton *tools = [self menu:SGL(@"Tools") items:^(SGRSkinRetro *skin) {
        return @[[skin item:SGL(@"Devices") on:NO tap:^(SGRSkinRetro *s) { [s fire:@"Components.ConnectButtonOutputSwitcher"]; }],
                 [UIMenu menuWithTitle:SGL(@"Player style") children:[skin styleItems]]];
    }];
    UIButton *help = [self menu:SGL(@"Help") items:^(SGRSkinRetro *skin) {
        UIAction *about = [skin item:[@"Vitrine Media Player " stringByAppendingString:@SG_VERSION] on:NO tap:^(SGRSkinRetro *s) {}];
        about.attributes = UIMenuElementAttributesDisabled;
        return @[about];
    }];
    return @[file, view, play, tools, help];
}

- (void (^)(CGContextRef))page {
    SGRNine m = measure(self.top, self.less, self.bounds.size.height / self.unit, self.maximized);
    BOOL max = self.maximized, volume = self.volume != nil;
    NSArray<NSString *> *menus = @[SGL(@"File"), SGL(@"View"), SGL(@"Play"), SGL(@"Tools"), SGL(@"Help")];
    NSString *nowPlaying = SGL(@"Now Playing");
    NSArray<NSString *> *tabs = @[nowPlaying, SGL(@"Lyrics"), SGL(@"Queue"), SGL(@"Devices"), SGL(@"Add to Library"), SGL(@"Skin Chooser")];
    NSString *name = @[@"Ambience : Water", @"Battery : Spiral", @"Bars and Waves : Ocean", @"Bars and Waves : Bars"][(NSUInteger)self.pick];
    return ^(CGContextRef context) {
        CGFloat t = m.top, l = m.less, x0 = m.stageX, w0 = m.stageW;
        UIColor *white = UIColor.whiteColor;
        // the window: title bar, menus, the blue edge
        SGRShadeBox(context, CGRectMake(0, 0, 440, 100 + t), 0, SGRStops({0, 0x0a4fd2, 1}, {0.6, 0x0555e6, 1}, {0.63, 0x4c9cff, 1},
            {0.67, 0x2580fc, 1}, {0.73, 0x0560ee, 1}, {0.91, 0x0a68fb, 1}, {0.96, 0x0148c6, 1}, {1, 0x00309a, 1}));
        SGRAppMark(context, 23, 80 + t);
        UIFont *caption = [UIFont fontWithName:@"TrebuchetMS-Bold" size:18] ?: [UIFont boldSystemFontOfSize:18];
        SGRText(@"Vitrine Media Player", 43.5, 82.5 + t, caption, SGRHex(0x0a1c66, 1), -1, 262);
        SGRText(@"Vitrine Media Player", 42, 81 + t, caption, white, -1, 262);
        captionButton(context, 310, 65 + t, NO);
        captionButton(context, 351, 65 + t, NO);
        captionButton(context, 392, 65 + t, YES);
        SGRWindowGlyphs(context, t, max);
        flat(context, CGRectMake(0, 100 + t, 440, 28), 0xece9d8, 1);
        flat(context, CGRectMake(0, 126 + t, 440, 2), 0xffffff, 1);
        CGFloat at[5] = {14, 56, 104, 150, 204}, wide[5] = {40, 46, 44, 52, 60};
        for (int i = 0; i < 5; i++) SGRText(menus[(NSUInteger)i], at[i], 113 + t, SGRNarrowFont(13, NO), UIColor.blackColor, -1, wide[i]);
        // what the skin floats on
        flat(context, CGRectMake(0, 128 + t, 440, m.height - 128 - t), 0xb4bbda, 1);
        SGRShadeBox(context, CGRectMake(0, 128 + t, 440, 24), 0, SGRStops({0, 0x56618a, 1}, {1, 0xb6bcda, 1}));
        SGRShadeBox(context, CGRectMake(0, 850 - l, 440, m.height - 850 + l), 0, SGRStops({0, 0xb4bbda, 0}, {0.45, 0x6b759f, 1}, {1, 0xaab2d6, 1}));
        // the skin's frame
        CGPathRef frame = SGRCorners(CGRectMake(6, 148 + t, 428, (812 - l) - (148 + t)), 14, 14, 0, 0);
        SGRShade(context, frame, CGPointMake(6, 148 + t), CGPointMake(130, 812 - l), SGRStops({0, 0x8397dc, 1}, {0.14, 0x5767ab, 1}, {0.75, 0x5465a9, 1}, {1, 0x8da1e2, 1}));
        CGPathRelease(frame);
        path(context, [NSString stringWithFormat:@"M7 %f Q7 %f 22 %f H420 Q433 %f 433 %f", 164 + t, 149 + t, 149 + t, 149 + t, 162 + t], 0, 0xa9c6ff, 1, 2);
        // the raised tab that names what plays
        CGPathRef tab = SGRPathMake([NSString stringWithFormat:@"M210 %f C236 %f 232 %f 262 %f H422 Q434 %f 434 %f V%f Z", 183 + t, 183 + t, 149 + t, 149 + t, 149 + t, 161 + t, 183 + t]);
        SGRShade(context, tab, CGPointMake(0, 149 + t), CGPointMake(0, 183 + t), SGRStops({0, 0xf4f7ff, 1}, {0.5, 0xd3dcf6, 1}, {1, 0xc6d2ee, 1}));
        SGRStroke(context, tab, SGRHex(0x8595cf, 1), 1);
        CGPathRelease(tab);
        SGRBox(context, CGRectMake(260, 154 + t, 166, 23), 3, SGRHex(0xfdfeff, 1));
        SGREdge(context, CGRectMake(260.5, 154.5 + t, 165, 22), 3, SGRHex(0x93a3d6, 1), 1);
        SGREdge(context, CGRectMake(266.5, 158.5 + t, 12, 14), 1, SGRHex(0x5c6fae, 1), 1);
        SGRTriangle(context, 272.5, 165.5 + t, 7, 1, SGRHex(kInk, 1));
        SGRText(nowPlaying, 286, 166.5 + t, SGRNarrowFont(13, NO), UIColor.blackColor, -1, 116);
        path(context, [NSString stringWithFormat:@"M406 %f L413 %f L420 %f", 162 + t, 169 + t, 162 + t], 0, kInk, 1, 3);
        aqua(context, 25, 167 + t, 10);
        path(context, [NSString stringWithFormat:@"M21 %f H29 L25 %f Z M21 %f H29 L25 %f Z", 166 + t, 161.5 + t, 169 + t, 173.5 + t], kInk, 0, 1, 1);
        // the light panel: an S into its top and, with the tabs, a curve back into the frame at its foot
        NSString *top = [NSString stringWithFormat:@"M10 %f Q10 %f 26 %f H90 C110 %f 108 %f 128 %f H434", 206 + t, 190 + t, 190 + t, 190 + t, 182 + t, 182 + t];
        NSString *panel = max ? [top stringByAppendingFormat:@" V%f H10 Z", 812 - l]
            : [top stringByAppendingFormat:@" V%f H108 V%f C108 %f 78 %f 48 %f C22 %f 10 %f 10 %f Z", 812 - l, 702 - l, 668 - l, 668 - l, 658 - l, 650 - l, 644 - l, 624 - l];
        CGPathRef light = SGRPathMake(panel);
        SGRShade(context, light, CGPointMake(10, 0), CGPointMake(112, 0), SGRStops({0, 0xffffff, 1}, {0.55, 0xe3e9f9, 1}, {1, 0xc5d2ee, 1}));
        CGPathRelease(light);
        path(context, top, 0, 0xffffff, 1, 2);
        if (!max) {
            for (int i = 0; i < 6; i++) {
                CGFloat y = m.tab + i * m.step, high = m.step - 2;
                if (!i) {
                    SGRShadeBox(context, CGRectMake(12, y, 80, high), 0, SGRStops({0, 0xd6e6fd, 1}, {1, 0xbdd0f2, 1}));
                    SGREdge(context, CGRectMake(12.5, y + 0.5, 79, high - 1), 0, SGRHex(0x8fa6d8, 1), 1);
                    SGRTriangle(context, 99, y + high / 2, 8, 1, SGRHex(kInk, 1));
                }
                flat(context, CGRectMake(12, y + high + 1, 94, 1), 0xaebbe2, 1);
                flat(context, CGRectMake(12, y + high + 2, 94, 1), 0xffffff, 1);
                // Two lines where the name has two words or more.
                NSString *tabName = tabs[(NSUInteger)i];
                NSRange space = [tabName rangeOfString:@" " options:NSBackwardsSearch];
                NSArray<NSString *> *words = space.location == NSNotFound ? @[tabName] : @[[tabName substringToIndex:space.location], [tabName substringFromIndex:space.location + 1]];
                for (NSUInteger k = 0; k < words.count; k++) {
                    SGRText(words[k], 19, y + high / 2 + ((CGFloat)k - (words.count - 1) / 2.0) * 15, SGRNarrowFont(12.5, YES), SGRHex(0x1b2248, 1), -1, i == 4 ? 60 : 72);
                }
            }
            CGFloat chevrons = m.tab + 6 * m.step + 12;
            for (int i = 0; i < 2; i++) path(context, [NSString stringWithFormat:@"M45 %f L52 %f L59 %f", chevrons + i * 7, chevrons + 7 + i * 7, chevrons + i * 7], 0, kInk, 1, 3);
            SGRBox(context, CGRectMake(102, 372 + t / 2 - l / 2, 9, 92), 4.5, SGRHex(0xe6ebfa, 1));
            SGREdge(context, CGRectMake(102.5, 372.5 + t / 2 - l / 2, 8, 91), 4, SGRHex(0x8b99c6, 1), 1);
            SGRText(@"›", 106.5, 417 + t / 2 - l / 2, SGRNarrowFont(13, YES), SGRHex(kInk, 1), 0, 0);
            path(context, [NSString stringWithFormat:@"M10 %f C36 %f 92 %f 104 %f", 660 - l, 678 - l, 672 - l, 706 - l], 0, 0xbed0ff, 0.75, 2);
        }
        // the stage
        SGRBox(context, CGRectMake(x0 - 2, 188 + t, w0 + 4, (778 - l) - (188 + t)), 8, SGRHex(0x8d9ccc, 1));
        CGPathRef stage = SGRCorners(CGRectMake(x0, 190 + t, w0, (776 - l) - (190 + t)), 0, 0, 12, 12);
        SGRFill(context, stage, UIColor.blackColor);
        CGPathRelease(stage);
        SGRShadeBox(context, CGRectMake(x0, m.bar - 14, w0, 28), 0, SGRStops({0, 0x2a3054, 1}, {1, 0x1c2140, 1}));
        paneIcon(context, x0 + 16, m.bar, 0);
        arrowKey(context, x0 + 38, m.bar, -1);
        arrowKey(context, x0 + 58, m.bar, 1);
        SGRText(name, x0 + 73, m.bar + 1, SGRNarrowFont(12, NO), white, -1, w0 - 140);
        paneIcon(context, x0 + w0 - 40, m.bar, 1);
        paneIcon(context, x0 + w0 - 16, m.bar, 2);
        SGRShadeBox(context, CGRectMake(x0, m.header, w0, 72), 0, SGRStops({0, 0x6b7ccb, 1}, {1, 0x5a6ab6, 1}));
        if (!max) {
            flat(context, CGRectMake(x0, m.header + 72, w0, 2), 0x8793c6, 1);
            flat(context, CGRectMake(x0, m.header + 74, w0, MAX(0, (752 - l) - m.header - 74)), 0x353f6b, 1);
        }
        SGRTriangle(context, x0 + 14, 763 - l, 8, 1, SGRHex(0x35e035, 1));
        // the grooves the seek handle and the volume run in
        SGRShadeBox(context, CGRectMake(148, 792 - l, 246, 5), 2.5, SGRStops({0, 0x8391c0, 1}, {1, 0xf2f5ff, 1}));
        for (int side = 0; side < 2; side++) {
            CGFloat x = side ? 396 : 112, way = side ? 1 : -1;
            aquaPill(context, CGRectMake(x, 785 - l, 34, 18));
            SGRTriangle(context, x + 17 - 4 * way, 794 - l, 6.5, (int)way, SGRHex(kInk, 1));
            SGRTriangle(context, x + 17 + 4 * way, 794 - l, 6.5, (int)way, SGRHex(kInk, 1));
        }
        // the control shelf, stepped up on the right
        CGContextSaveGState(context);
        CGContextTranslateCTM(context, 0, -l);
        NSString *outline = @"M8 826 Q8 812 24 812 H420 Q434 812 434 826 V874 Q434 886 422 886 H412 C394 886 390 898 370 898 H112 C74 898 60 908 36 902 C14 896 8 878 8 860 Z";
        CGPathRef shelf = SGRPathMake(outline);
        CGContextSaveGState(context);
        CGContextSetShadowWithColor(context, CGSizeMake(0, 4), 10, SGRHex(0x0a1446, 0.45).CGColor);
        SGRFill(context, shelf, SGRHex(0xdfe9fb, 1));
        CGContextRestoreGState(context);
        SGRShade(context, shelf, CGPointMake(0, 812), CGPointMake(0, 898), kAqua);
        SGRStroke(context, shelf, SGRHex(0x8391bd, 1), 1.2);
        CGPathRelease(shelf);
        path(context, @"M10 828 Q10 814 24 814 H420 Q432 814 432 826", 0, 0xffffff, 1, 2);
        CGPathRef waist = SGRPathMake(@"M107 837 C119 837 120 845 127.5 845 C135 845 136 837 148 837 A23 23 0 0 1 148 883 C136 883 135 875 127.5 875 C120 875 119 883 107 883 A23 23 0 0 1 107 837 Z");
        SGRShade(context, waist, CGPointMake(0, 836), CGPointMake(0, 886), kAqua);
        SGRStroke(context, waist, SGRHex(0x8391bd, 1), 1.2);
        CGPathRelease(waist);
        SGRDot(context, 48, 856, 33, SGRHex(0xd5dbee, 1));
        SGRDot(context, 48, 856, 31, SGRHex(0x7382ac, 1));
        SGRGlossOrb(context, 48, 856, 29, 0xffd36a, 0xe0561a);
        aqua(context, 107, 860, 18);
        aqua(context, 148, 860, 18);
        flat(context, CGRectMake(99, 854, 3, 12), kInk, 1);
        SGRTriangle(context, 110, 860, 11, -1, SGRHex(kInk, 1));
        SGRTriangle(context, 145, 860, 11, 1, SGRHex(kInk, 1));
        flat(context, CGRectMake(153, 854, 3, 12), kInk, 1);
        if (volume) {
            aqua(context, 192, 860, 16);
            SGRSpeakerGlyph(context, 190, 860, SGRHex(kInk, 1));
            path(context, @"M312 849 V867 L262 864 Z", 0xeef3fe, 0x98a7d2, 1, 1);
        }
        aqua(context, 350, 860, 17);
        aqua(context, 393, 860, 17);
        for (int a = 0; a < 3; a++) for (int b = 0; b <= a; b++) SGRDot(context, 427 - b * 5, 934 - (2 - a) * 5, 1.5, white);
        CGContextRestoreGState(context);
        flat(context, CGRectMake(0, 128 + t, 4, m.height - 128 - t), 0x0a50d8, 1);
        flat(context, CGRectMake(436, 128 + t, 4, m.height - 128 - t), 0x0a50d8, 1);
        flat(context, CGRectMake(4, 128 + t, 1, m.height - 128 - t), 0xffffff, 0.35);
    };
}

- (void)place {
    [super place];
    CGFloat unit = self.unit;
    BOOL max = self.maximized;
    SGRNine m = measure(self.top, self.less, self.bounds.size.height / unit, max);
    CGFloat t = m.top, l = m.less, x0 = m.stageX, w0 = m.stageW;
    [self put:_minimize x:327 y:80 + t w:38 h:40];
    [self put:_maximize x:368 y:80 + t w:38 h:40];
    [self put:self.close x:409 y:80 + t w:38 h:40];
    for (int i = 0; i < 5; i++) {
        CGFloat at[5] = {10, 50, 98, 144, 198}, wide[5] = {40, 46, 44, 52, 52};
        _menus[(NSUInteger)i].frame = [self x:at[i] y:100 + t w:wide[i] h:28];
    }
    _chooser.frame = [self x:8 y:62 + t w:240 h:38];
    [self put:_restore x:25 y:167 + t w:24 h:24];
    [self put:self.queue x:343 y:166 + t w:166 h:25];
    for (SGRSkinButton *tab in @[self.lyrics, _tabQueue, self.device, self.like, self.more]) tab.hidden = max;
    _styles.hidden = _handle.hidden = max;
    NSArray<UIView *> *tabs = @[self.lyrics, _tabQueue, self.device, self.like, _styles];
    for (NSUInteger i = 0; i < tabs.count; i++) {
        CGRect frame = [self x:12 y:m.tab + (i + 1) * m.step w:90 h:m.step];
        if ([tabs[i] isKindOfClass:UIButton.class]) tabs[i].frame = frame;
        else [self put:tabs[i] x:57 y:m.tab + (i + 1.5) * m.step w:90 h:m.step];
    }
    [self put:self.more x:52 y:m.tab + 6 * m.step + 19 w:44 h:30];
    [self put:_handle x:106 y:418 + t / 2 - l / 2 w:16 h:92];

    self.vis.frame = [self x:x0 y:204 + t w:w0 h:m.visH];
    _picture.frame = self.vis.frame;
    [self put:_pane x:x0 + 16 y:m.bar w:20 h:28];
    [self put:_back x:x0 + 38 y:m.bar w:20 h:28];
    [self put:_forward x:x0 + 58 y:m.bar w:20 h:28];
    [self put:_full x:x0 + w0 - 40 y:m.bar w:22 h:28];
    [self put:_list x:x0 + w0 - 16 y:m.bar w:22 h:28];

    self.art.frame = [self x:x0 + w0 - 68 y:m.header + 6 w:60 h:60];
    UIFont *title = SGRNarrowFont(15 * unit, YES), *artist = SGRNarrowFont(12 * unit, NO);
    self.title.text = self.songTitle;
    [self line:self.title font:title x:x0 + 10 y:m.header + 27 w:w0 - 88];
    [self line:self.artist font:artist x:x0 + 10 y:m.header + 47 w:w0 - 88];
    for (UILabel *line in self.lines) line.alpha = max ? 0 : 1;
    CGFloat step = MIN(17, MAX(12, ((752 - l) - m.header - 80) / 3));
    [self lines:self.lines font:SGRNarrowFont(11.5 * unit, NO) x:x0 + 10 y:m.header + 74 + step * 0.7 step:step w:w0 - 20];

    [self line:self.elapsed font:SGRNarrowFont(11 * unit, YES) x:x0 + w0 - 10 y:764 - l w:-70];
    CGPoint chorus = CGPointMake((x0 + 80) * unit, (764 - l) * unit);
    [self.chorus placeAt:chorus like:self.elapsed];
    self.chorus.reach = UIEdgeInsetsMake(10, 12, 10, 12);

    [self progressX:148 y:794.5 - l w:246 knob:CGSizeMake(26, 19) draw:^(CGContextRef context) {
        CGRect r = CGRectMake(0, 0, 26, 19);
        SGRShadeBox(context, r, 5, SGRStops({0, 0xffffff, 1}, {1, 0xcfe0ee, 1}));
        CGContextSaveGState(context);
        CGPathRef clip = SGRCorners(r, 5, 5, 5, 5);
        CGContextAddPath(context, clip);
        CGContextClip(context);
        CGPathRelease(clip);
        for (int side = 0; side < 2; side++) SGRShadeBox(context, CGRectMake(side ? 19.5 : 0, 0, 6.5, 19), 0, SGRStops({0, 0x8ef27a, 1}, {0.45, 0x23bd23, 1}, {1, 0x0e7a14, 1}));
        CGContextRestoreGState(context);
        SGREdge(context, CGRectInset(r, 0.5, 0.5), 5, SGRHex(0x2d5a48, 1), 1);
    }];
    self.progress.lineWidth = 3 * unit;
    [self put:_rewind x:129 y:794 - l w:34 h:28];
    [self put:_onward x:413 y:794 - l w:34 h:28];

    [self put:self.play x:48 y:856 - l w:64 h:64];
    [self put:self.previous x:107 y:860 - l w:40 h:44];
    [self put:self.next x:148 y:860 - l w:40 h:44];
    [self placeVolume:CGRectMake(214, 839 - l, 98, 42)];
    [self put:self.shuffle x:350 y:860 - l w:36 h:36];
    [self put:self.repeat x:393 y:860 - l w:36 h:36];
}

- (void)showFaces {
    BOOL playing = [self.play.accessibilityLabel isEqualToString:SGL(@"Pause")], liked = self.liked;
    BOOL shuffling = self.shuffling, repeating = self.repeating, one = self.repeatingOne;
    self.play.face = [self face:CGSizeMake(64, 64) draw:^(CGContextRef context) { SGRPlayGlyph(context, 32, 32, 18, UIColor.whiteColor, playing); }];
    CGFloat step = measure(self.top, self.less, 956 - self.less, self.maximized).step;
    self.like.face = [self face:CGSizeMake(90, step) draw:^(CGContextRef context) {
        SGRHeartGlyph(context, 78, step / 2, 7, SGRHex(liked ? 0xe3202c : 0x6f7b94, 1), liked);
    }];
    void (^mode)(SGRSkinButton *, BOOL, BOOL) = ^(SGRSkinButton *button, BOOL on, BOOL repeat) {
        button.face = [self face:CGSizeMake(36, 36) draw:^(CGContextRef context) {
            if (on) {
                CGPathRef ball = CGPathCreateWithEllipseInRect(CGRectMake(3, 3, 30, 30), NULL);
                SGRShade(context, ball, CGPointMake(18, 3), CGPointMake(18, 33), SGRStops({0, 0x2f9e2a, 1}, {1, 0x8ef27a, 1}));
                CGPathRelease(ball);
            }
            UIColor *ink = on ? UIColor.whiteColor : SGRHex(kInk, 1);
            if (repeat) SGRRepeatGlyph(context, 18, 18, ink, one);
            else SGRShuffleGlyph(context, 18, 18, ink);
        }];
    };
    mode(self.shuffle, shuffling, NO);
    mode(self.repeat, repeating, YES);
}

- (void)pickVisualization:(NSInteger)index {
    [super pickVisualization:index];
    [self setNeedsLayout];   // the page names it
}
@end
