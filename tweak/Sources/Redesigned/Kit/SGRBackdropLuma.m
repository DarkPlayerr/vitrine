#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "SGRBackdropLuma.h"

// -[_UILumaTrackingBackdropView] (UIKitCore, iOS 27.2). It starts paused, and calls its delegate with 1 for a light
// background and 2 for a dark one as the mean luminance leaves the two boundaries.
typedef struct { double minimum, maximum; } SGRLumaBounds;
@interface NSObject (SGRLumaTracker)
- (instancetype)initWithTransitionBoundaries:(SGRLumaBounds)bounds delegate:(id)delegate frame:(CGRect)frame;
- (void)setPaused:(BOOL)paused;
- (void)unpauseAfterSeedingWithLumaLevel:(NSUInteger)level;
@end

static const NSUInteger kLight = 1, kDark = 2;
// Bright once a little under half of the pane is white, and dark again only well below, so a gray does not flicker.
static const SGRLumaBounds kBounds = {0.3, 0.45};

@interface SGRLumaWatch : UIView
@property (nonatomic, weak) UIView *target;
@property (nonatomic, copy) void (^changed)(UIView *view);
@property (nonatomic) BOOL bright;
@end

@implementation SGRLumaWatch {
    UIView *_tracker;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    _tracker = (UIView *)[[NSClassFromString(@"_UILumaTrackingBackdropView") alloc] initWithTransitionBoundaries:kBounds delegate:self frame:self.bounds];
    _tracker.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tracker.userInteractionEnabled = NO;
    [self addSubview:_tracker];
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) return;
    [(id)_tracker setPaused:NO];
    [(id)_tracker unpauseAfterSeedingWithLumaLevel:_bright ? kLight : kDark];
}

- (void)backgroundLumaView:(id)view didTransitionToLevel:(NSUInteger)level {
    BOOL bright = level == kLight;
    UIView *target = _target;
    if (bright == _bright || !target) return;
    _bright = bright;
    SGLog(@"bar glass: %@ behind %@", bright ? @"bright" : @"dark", target.superview.class);
    if (_changed) _changed(target);
}
@end

static BOOL trackerAvailable(void) {
    static BOOL available;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class tracker = NSClassFromString(@"_UILumaTrackingBackdropView");
        available = [tracker instancesRespondToSelector:@selector(initWithTransitionBoundaries:delegate:frame:)]
            && [tracker instancesRespondToSelector:@selector(setPaused:)]
            && [tracker instancesRespondToSelector:@selector(unpauseAfterSeedingWithLumaLevel:)];
        if (!available) SGLog(@"bar glass: no luminance tracker, the bars stay dimmed");
    });
    return available;
}

BOOL SGRBrightBehind(UIView *view, void (^changed)(UIView *view)) {
    if (!trackerAvailable()) return YES;
    static char kWatchKey;
    SGRLumaWatch *watch = objc_getAssociatedObject(view, &kWatchKey);
    if (!watch) {
        watch = [SGRLumaWatch new];
        watch.target = view;
        objc_setAssociatedObject(view, &kWatchKey, watch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    watch.changed = changed;
    // Outside any effect view around the pane: a visual effect view takes no subviews of its own, and its glass would be
    // what is measured.
    UIView *under = view;
    while ([under.superview isKindOfClass:UIVisualEffectView.class] || [under.superview.superview isKindOfClass:UIVisualEffectView.class]) under = under.superview;
    UIView *host = under.superview;
    if (host && watch.superview != host) {
        [watch removeFromSuperview];
        [host insertSubview:watch belowSubview:under];
        [NSLayoutConstraint activateConstraints:@[
            [watch.leftAnchor constraintEqualToAnchor:view.leftAnchor], [watch.rightAnchor constraintEqualToAnchor:view.rightAnchor],
            [watch.topAnchor constraintEqualToAnchor:view.topAnchor], [watch.bottomAnchor constraintEqualToAnchor:view.bottomAnchor],
        ]];
    }
    return watch.bright;
}
