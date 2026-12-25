#import "SkinVis.h"
#import "SkinArt.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Player/SGRSpectrum.h"
#import <QuartzCore/QuartzCore.h>

// A band's level is shown from kRange dB under the loudest of late, which falls kPeakFall dB a second and never under
// kPeakFloor, with the highs raised kTilt dB a band so they move too.
static const float kTilt = 1.1f, kRange = 32, kPeakFall = 6, kPeakFloor = -42;

// What one frame is drawn from. Made on the main thread, read on the drawing queue.
typedef struct {
    float bands[SGRSpectrumBands], caps[SGRSpectrumBands], wave[SGRSpectrumWave];
    float kick, time;
} SGRSound;

static float sample(const float *values, int count, float share) {
    float at = share * (count - 1);
    int low = (int)at;
    low = MAX(0, MIN(count - 1, low));
    int high = MIN(count - 1, low + 1);
    return values[low] + (values[high] - values[low]) * (at - low);
}

// The picture a frame is drawn into, running down as UIKit's do.
static CGContextRef canvas(size_t width, size_t height) CF_RETURNS_RETAINED;
static CGContextRef canvas(size_t width, size_t height) {
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(NULL, width, height, 8, 0, space, (uint32_t)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    CGColorSpaceRelease(space);
    CGContextTranslateCTM(context, 0, height);
    CGContextScaleCTM(context, 1, -1);
    CGContextSetInterpolationQuality(context, kCGInterpolationLow);   // the echo is soft anyway, and this is most of its cost
    return context;
}

// The last frame again, grown by `grow` and turned by `turn` about `about`, then moved down by `fall`.
static void echo(CGContextRef context, CGImageRef last, CGSize size, CGPoint about, CGFloat grow, CGFloat turn, CGFloat fall, CGFloat alpha) {
    if (!last) return;
    CGContextSaveGState(context);
    CGContextSetAlpha(context, alpha);
    CGContextTranslateCTM(context, about.x, about.y + fall);
    CGContextRotateCTM(context, turn);
    CGContextScaleCTM(context, grow, grow);
    CGContextTranslateCTM(context, -about.x, -about.y);
    // The picture is upside down to this context's own way of drawing one.
    CGContextTranslateCTM(context, 0, size.height);
    CGContextScaleCTM(context, 1, -1);
    CGContextDrawImage(context, CGRectMake(0, 0, size.width, size.height), last);
    CGContextRestoreGState(context);
}

static UIColor *hue(CGFloat degrees, CGFloat saturation, CGFloat brightness, CGFloat alpha) {
    return [UIColor colorWithHue:fmod(degrees + 360, 360) / 360 saturation:saturation brightness:brightness alpha:alpha];
}

static void drawAnalyzer(CGContextRef context, const SGRSound *sound, CGSize size) {
    const int bars = 19, segments = 16;
    CGFloat wide = size.width / bars, high = size.height / segments;
    for (int i = 0; i < bars; i++) {
        float level = sample(sound->bands, SGRSpectrumBands, (float)i / (bars - 1)), cap = sample(sound->caps, SGRSpectrumBands, (float)i / (bars - 1));
        int lit = (int)lroundf(level * segments);
        for (int k = 0; k < lit; k++) {
            float up = (float)k / (segments - 1);
            uint32_t color = up > 0.82f ? 0xef3b17 : up > 0.66f ? 0xe88a10 : up > 0.45f ? 0xd6d21a : up > 0.2f ? 0x4cc417 : 0x2a9410;
            CGContextSetFillColorWithColor(context, SGRHex(color, 1).CGColor);
            CGContextFillRect(context, CGRectMake(i * wide, size.height - (k + 1) * high, wide * 0.8, high * 0.8));
        }
        CGContextSetFillColorWithColor(context, SGRHex(0xb8b8c0, 1).CGColor);
        CGContextFillRect(context, CGRectMake(i * wide, size.height - MAX(1, lroundf(cap * segments)) * high - 1, wide * 0.8, high * 0.4));
    }
}

static void drawScope(CGContextRef context, const SGRSound *sound, CGSize size) {
    CGFloat dot = size.width / 60;
    CGContextSetFillColorWithColor(context, SGRHex(0x123018, 1).CGColor);
    for (CGFloat x = 0; x < size.width; x += dot * 2.6) CGContextFillRect(context, CGRectMake(x, size.height / 2, dot * 0.7, dot * 0.7));
    for (CGFloat x = 0; x < size.width; x += dot) {
        float v = sample(sound->wave, SGRSpectrumWave, x / size.width);
        CGFloat y = MIN(size.height - dot, MAX(0, size.height / 2 - v * size.height * 0.45));
        CGContextSetFillColorWithColor(context, SGRHex(fabsf(v) > 0.7f ? 0xf4f4f4 : fabsf(v) > 0.4f ? 0xb9f2b9 : 0x3fe03f, 1).CGColor);
        CGContextFillRect(context, CGRectMake(x, y, dot, dot));
    }
}

static void drawBars(CGContextRef context, const SGRSound *sound, CGSize size) {
    const int bars = 30;
    CGFloat unit = size.width / 330, wide = (size.width - 20 * unit) / bars, room = size.height - 40 * unit, base = size.height - 12 * unit;
    for (int i = 0; i < bars; i++) {
        float level = sample(sound->bands, SGRSpectrumBands, (float)i / (bars - 1)), cap = sample(sound->caps, SGRSpectrumBands, (float)i / (bars - 1));
        CGFloat x = 10 * unit + i * wide, tall = level * room;
        if (tall > 1) SGRShadeBox(context, CGRectMake(x, base - tall, wide * 0.78, tall), 0, SGRStops({0, 0xd8fff0, 1}, {0.25, 0x33e0a8, 1}, {1, 0x0b3f8a, 1}));
        CGContextSetFillColorWithColor(context, SGRHex(0xbfe4ff, 1).CGColor);
        CGContextFillRect(context, CGRectMake(x, base - 4 * unit - cap * room, wide * 0.78, 3 * unit));
    }
}

static void drawWaves(CGContextRef context, const SGRSound *sound, CGSize size) {
    CGFloat unit = size.width / 330, w = size.width, h = size.height;
    CGContextSetBlendMode(context, kCGBlendModePlusLighter);
    SGRBall(context, CGPointMake(w / 2, h / 2), MAX(w, h), CGPointMake(w / 2, h / 2), w * 0.7, SGRHex(0x1450aa, 0.25 + sound->kick * 0.25), SGRHex(0, 0));
    static const uint32_t colors[] = {0x1b3fd0, 0x1673e6, 0x19b4e8, 0x5ff2e0, 0xffffff};
    for (int k = 0; k < 5; k++) {
        for (int side = -1; side <= 1; side += 2) {
            CGContextBeginPath(context);
            for (CGFloat x = 0; x <= w; x += 4) {
                float u = x / w, v = sample(sound->wave, SGRSpectrumWave, fmodf(u + k * 0.035f, 1));
                CGFloat y = h / 2 + side * ((4 - k) * 9 * unit + v * h * (0.14 + k * 0.03) * sinf(u * (float)M_PI));
                if (x == 0) CGContextMoveToPoint(context, x, y);
                else CGContextAddLineToPoint(context, x, y);
            }
            CGContextSetStrokeColorWithColor(context, SGRHex(colors[k], 0.35 + k * 0.13).CGColor);
            CGContextSetLineWidth(context, (k == 4 ? 1.4 : 2.4) * unit);
            CGContextStrokePath(context);
        }
    }
}

// A closed ring about the middle of the waveform's shape.
static void ring(CGContextRef context, const SGRSound *sound, CGPoint middle, CGFloat radius, CGFloat swing, CGFloat wide, CGFloat ripple, CGFloat turn, int points) {
    CGContextBeginPath(context);
    for (int i = 0; i <= points; i++) {
        float u = (float)i / points, angle = u * 2 * (float)M_PI + (float)turn;
        CGFloat r = radius + sample(sound->wave, SGRSpectrumWave, u) * swing + ripple * sinf(angle * 5 + sound->time * 2);
        CGPoint at = CGPointMake(middle.x + cosf(angle) * r * wide, middle.y + sinf(angle) * r);
        if (i) CGContextAddLineToPoint(context, at.x, at.y);
        else CGContextMoveToPoint(context, at.x, at.y);
    }
}

static void drawVortex(CGContextRef context, CGImageRef last, const SGRSound *sound, CGSize size) {
    CGPoint middle = CGPointMake(size.width / 2, size.height / 2);
    CGFloat unit = size.width / 340;
    CGContextSetFillColorWithColor(context, UIColor.blackColor.CGColor);
    CGContextFillRect(context, (CGRect){CGPointZero, size});
    echo(context, last, size, middle, 1.05, 0.045, 0, 0.93);
    CGContextSetBlendMode(context, kCGBlendModePlusLighter);
    ring(context, sound, middle, (52 + sound->kick * 30) * unit, 40 * unit, 1, 12 * unit, sound->time * 0.7, 180);
    CGContextSetStrokeColorWithColor(context, hue(sound->time * 55, 0.95, 0.9, 1).CGColor);
    CGContextSetLineWidth(context, 3 * unit);
    CGContextStrokePath(context);
}

static void drawWater(CGContextRef context, CGImageRef last, const SGRSound *sound, CGSize size) {
    CGPoint middle = CGPointMake(size.width / 2, size.height / 2);
    CGFloat unit = size.width / 340, tint = 222 + 34 * sinf(sound->time * 0.25f);
    CGContextSetFillColorWithColor(context, hue(tint, 1, 0.34, 1).CGColor);
    CGContextFillRect(context, (CGRect){CGPointZero, size});
    echo(context, last, size, middle, 1.075, 0, 0, 0.9);
    CGContextSetBlendMode(context, kCGBlendModePlusLighter);
    ring(context, sound, middle, (24 + sound->kick * 34) * unit, 18 * unit, 1.5, 0, 0, 90);
    CGContextSetStrokeColorWithColor(context, hue(tint, 0.9, 1, 0.45).CGColor);
    CGContextSetLineWidth(context, 6 * unit);
    CGContextStrokePath(context);
    ring(context, sound, middle, (74 + sound->kick * 20) * unit, 22 * unit, 1.4, 6 * unit, -sound->time, 90);
    CGContextSetStrokeColorWithColor(context, hue(tint + 18, 1, 0.96, 0.28).CGColor);
    CGContextSetLineWidth(context, 4 * unit);
    CGContextStrokePath(context);
    CGFloat bloom = (34 + sound->kick * 36) * unit;
    SGRBall(context, middle, bloom, middle, bloom, hue(tint, 0.15, 1, 0.5), hue(tint, 1, 1, 0));
    // The streak of light across it.
    CGContextSaveGState(context);
    CGContextTranslateCTM(context, middle.x, middle.y);
    CGContextScaleCTM(context, 1, 0.06 + sound->kick * 0.04);
    SGRBall(context, CGPointZero, size.width * 0.55, CGPointZero, size.width * 0.55, hue(tint, 0.3, 1, 0.55), hue(tint, 0.8, 1, 0));
    CGContextRestoreGState(context);
}

static void drawAlchemy(CGContextRef context, CGImageRef last, const SGRSound *sound, CGSize size) {
    CGFloat unit = size.width / 340;
    CGContextSetFillColorWithColor(context, UIColor.blackColor.CGColor);
    CGContextFillRect(context, (CGRect){CGPointZero, size});
    echo(context, last, size, CGPointMake(size.width / 2, size.height * 0.36), 1.035, 0, 4 * unit, 0.9);
    CGContextSetBlendMode(context, kCGBlendModePlusLighter);
    CGPoint middle = CGPointMake(size.width / 2, size.height * 0.4);
    CGFloat scales[2] = {1, 0.62}, widths[2] = {2, 2.5}, turns[2] = {2, -3};
    UIColor *colors[2] = {hue(272 + 22 * sinf(sound->time * 0.7f), 0.9, 0.98, 0.4), hue(38 + 20 * sinf(sound->time * 0.9f), 0.9, 0.98, 0.45)};
    for (int crown = 0; crown < 2; crown++) {
        CGContextBeginPath(context);
        for (int i = 0; i <= 36; i++) {
            float u = i / 36.0f, angle = u * 2 * (float)M_PI - (float)M_PI_2, side = 1 - fabsf(u * 2 - 1);
            float level = sample(sound->bands, SGRSpectrumBands, side * 0.8f) * (0.7f + 0.3f * sinf(side * 17 + sound->time * (float)turns[crown]));
            CGFloat r = scales[crown] * 1.3 * (i % 2 ? 24 : 34 + 74 * level) * unit;
            CGPoint at = CGPointMake(middle.x + cosf(angle) * r, middle.y + sinf(angle) * r * 0.82);
            if (i) CGContextAddLineToPoint(context, at.x, at.y);
            else CGContextMoveToPoint(context, at.x, at.y);
        }
        CGContextClosePath(context);
        CGContextSetStrokeColorWithColor(context, colors[crown].CGColor);
        CGContextSetLineWidth(context, widths[crown] * unit);
        CGContextStrokePath(context);
    }
}

static CGImageRef frame(SGRVisKind kind, CGImageRef last, const SGRSound *sound, size_t width, size_t height) CF_RETURNS_RETAINED;
static CGImageRef frame(SGRVisKind kind, CGImageRef last, const SGRSound *sound, size_t width, size_t height) {
    CGContextRef context = canvas(width, height);
    if (!context) return NULL;
    CGSize size = CGSizeMake(width, height);
    UIGraphicsPushContext(context);
    switch (kind) {
        case SGRVisAnalyzer: drawAnalyzer(context, sound, size); break;
        case SGRVisScope: drawScope(context, sound, size); break;
        case SGRVisBars: drawBars(context, sound, size); break;
        case SGRVisWaves: drawWaves(context, sound, size); break;
        case SGRVisVortex: drawVortex(context, last, sound, size); break;
        case SGRVisWater: drawWater(context, last, sound, size); break;
        case SGRVisAlchemy: drawAlchemy(context, last, sound, size); break;
    }
    UIGraphicsPopContext();
    CGImageRef image = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    return image;
}

// The display link's target, which it keeps, so that the view is not kept by it.
@interface SGRVisTick : NSObject
@property (nonatomic, weak) SGRSkinVis *view;
@end

@interface SGRSkinVis ()
- (void)tick:(CADisplayLink *)link;
@end

@implementation SGRVisTick
- (void)tick:(CADisplayLink *)link { [self.view tick:link]; }
@end

@implementation SGRSkinVis {
    CADisplayLink *_link;
    SGRSound _sound;
    float _peak, _wavePeak, _low, _fall[SGRSpectrumBands];
    CFTimeInterval _last;
    uint64_t _generation;
    CFTimeInterval _fresh;
    CGImageRef _picture;   // the last frame
    BOOL _drawing;
    NSUInteger _round;     // raised when a frame on its way is no longer wanted
    CGSize _sized;
}

static dispatch_queue_t drawingQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("com.vitrine.player.visualization", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0));
    });
    return queue;
}

- (instancetype)initWithFrame:(CGRect)rect {
    if (!(self = [super initWithFrame:rect])) return nil;
    self.userInteractionEnabled = NO;
    self.clipsToBounds = YES;
    _peak = kPeakFloor;
    _wavePeak = 0.05f;
    return self;
}

- (void)dealloc {
    if (_link) SGRPlayerSoundWanted(NO);
    [_link invalidate];
    CGImageRelease(_picture);
}

- (void)setMoving:(BOOL)moving {
    if (_moving == moving) return;
    _moving = moving;
    if (moving) {
        SGRPlayerSoundWanted(YES);
        SGRVisTick *tick = [SGRVisTick new];
        tick.view = self;
        // repeats: the visualization moves with the sound; ends when the style stops moving (-setMoving:NO)
        _link = [CADisplayLink displayLinkWithTarget:tick selector:@selector(tick:)];
        _link.preferredFrameRateRange = CAFrameRateRangeMake(20, 30, 30);
        _last = 0;
        [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    } else if (_link) {
        [_link invalidate];
        _link = nil;
        SGRPlayerSoundWanted(NO);
    }
}

- (void)setKind:(SGRVisKind)kind {
    if (_kind == kind) return;
    _kind = kind;
    [self restart];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGSizeEqualToSize(_sized, self.bounds.size)) return;
    _sized = self.bounds.size;
    [self restart];
}

// Another kind or size starts from nothing, with a still frame for a song that is paused.
- (void)restart {
    _round++;
    _drawing = NO;
    CGImageRelease(_picture);
    _picture = NULL;
    self.layer.contents = nil;
    [self render:24];
}

// The size a frame is drawn at. The soft ones are drawn small and scaled up; lines and bars at the screen's sharpness.
- (CGSize)pictureSize {
    CGSize size = self.bounds.size;
    if (size.width <= 0 || size.height <= 0) return CGSizeZero;
    BOOL soft = _kind == SGRVisVortex || _kind == SGRVisWater || _kind == SGRVisAlchemy;
    // The water is all glow and costs the most, so it is drawn the smallest.
    CGFloat width = _kind == SGRVisWater ? 220 : soft ? 340 : size.width * MIN(2, self.traitCollection.displayScale);
    return CGSizeMake(round(width), round(width * size.height / size.width));
}

// `warm` frames in one go, each on the one before, for a picture that already has its trails.
- (void)render:(int)warm {
    CGSize size = [self pictureSize];
    if (size.width < 1 || size.height < 1 || _drawing) return;
    _drawing = YES;
    SGRSound sound = _sound;
    SGRVisKind kind = _kind;
    NSUInteger round = _round;
    CGImageRef last = CGImageRetain(_picture);
    __weak SGRSkinVis *weakSelf = self;
    dispatch_async(drawingQueue(), ^{
        CGImageRef image = last;
        SGRSound each = sound;
        for (int i = 0; i < MAX(1, warm); i++) {
            each.time += i ? 1.0f / 30 : 0;
            CGImageRef next = frame(kind, image, &each, (size_t)size.width, (size_t)size.height);
            CGImageRelease(image);
            image = next;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            SGRSkinVis *view = weakSelf;
            if (view && view->_round == round) {
                CGImageRelease(view->_picture);
                view->_picture = CGImageRetain(image);
                view.layer.contents = (__bridge id)image;
                view->_drawing = NO;
            }
            CGImageRelease(image);
        });
    });
}

- (void)tick:(CADisplayLink *)link {
    CFTimeInterval now = link.timestamp;
    float dt = _last ? (float)MIN(now - _last, 0.1) : 1.0f / 30;
    _last = now;
    float levels[SGRSpectrumBands], wave[SGRSpectrumWave];
    uint64_t generation = SGRSpectrumRead(levels);
    if (generation != _generation) {
        _generation = generation;
        _fresh = now;
    }
    // No sound of this phone's: paused, or playing on another device.
    BOOL silent = now - _fresh > 0.3;
    SGRSpectrumReadWave(wave);
    float loudest = kPeakFloor, high = 0.05f;
    for (int i = 0; i < SGRSpectrumBands; i++) {
        levels[i] += kTilt * i;
        loudest = fmaxf(loudest, levels[i]);
    }
    for (int i = 0; i < SGRSpectrumWave; i++) high = fmaxf(high, fabsf(wave[i]));
    if (!silent) _peak = fmaxf(fmaxf(loudest, _peak - kPeakFall * dt), kPeakFloor);
    _wavePeak = fmaxf(high, _wavePeak * (1 - 0.6f * dt));
    float low = 0;
    for (int i = 0; i < SGRSpectrumBands; i++) {
        float to = silent ? 0 : fminf(1, fmaxf(0, (levels[i] - (_peak - kRange)) / kRange));
        float *level = &_sound.bands[i];
        *level += (to - *level) * fminf(1, dt * (to > *level ? 30 : 9));
        if (*level >= _sound.caps[i]) {
            _sound.caps[i] = *level;
            _fall[i] = 0;
        } else {
            _fall[i] += dt * 1.1f;
            _sound.caps[i] = fmaxf(*level, _sound.caps[i] - _fall[i] * dt);
        }
        if (i < 4) low += to / 4;
    }
    for (int i = 0; i < SGRSpectrumWave; i++) _sound.wave[i] = silent ? _sound.wave[i] * 0.85f : wave[i] / _wavePeak * 0.9f;
    // The kick is what the lows rise by over their own average.
    _sound.kick = fmaxf(fminf(1, fmaxf(0, (low - _low) * 3.5f)), _sound.kick * (1 - 6 * dt));
    _low += (low - _low) * fminf(1, dt * 4);
    _sound.time += dt;
    [self render:1];
}
@end
