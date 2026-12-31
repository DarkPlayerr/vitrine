// The landscape player's picture (PlayerLandscape.h), fading out toward the player's controls into the field behind it.
//
// The animated artwork's clip plays over the still picture, under the same fade. The clip is the one the portrait player
// has (SGRPlayerMotionClip), whose own copy is held still under this screen, so there is none under Reduce Motion or
// in Low Power Mode. It plays while the song does, in a window, with the app in front.
#import <AVFoundation/AVFoundation.h>
#import "Redesigned/Kit/SGRKit.h"
#import "Shared/Player/PlayerState.h"
#import "Player.h"
#import "PlayerLandscape.h"

// Where the picture starts to fade, as a share of its width. It is gone at its edge.
static const CGFloat kFadeFrom = 0.55;

@interface SGRLandscapeCover () <SGPlayerStateObserver>
@end

// A view-backed mask participates in the same UIView frame animation as the cover;
// an independently laid-out CALayer otherwise jumps to its final size on the first frame.
@interface SGRLandscapeCoverMask : UIView
@end
@implementation SGRLandscapeCoverMask
+ (Class)layerClass { return CAGradientLayer.class; }
@end

static char kShadowKey;

@implementation SGRLandscapeCover {
    UIImageView *_still;
    SGRLandscapeCoverMask *_mask;
    CAGradientLayer *_fade;
    NSArray *_edgeColors, *_cardColors;
    BOOL _queueCard;
    UIView *_clip;
    NSURL *_file;
    AVQueuePlayer *_player;
    AVPlayerLooper *_looper;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    _still = [UIImageView new];
    _still.contentMode = UIViewContentModeScaleAspectFill;
    _still.clipsToBounds = YES;
    [self addSubview:_still];
    // Eased at both ends: a straight ramp shows a line where it starts.
    _mask = [SGRLandscapeCoverMask new];
    _fade = (CAGradientLayer *)_mask.layer;
    _fade.startPoint = CGPointMake(0, 0.5);
    _fade.endPoint = CGPointMake(1, 0.5);
    NSMutableArray *colors = [NSMutableArray new], *stops = [NSMutableArray new];
    for (int i = 0; i <= 8; i++) {
        CGFloat t = i / 8.0;
        [colors addObject:(id)[UIColor colorWithWhite:0 alpha:1 - t * t * (3 - 2 * t)].CGColor];
        [stops addObject:@(kFadeFrom + (1 - kFadeFrom) * t)];
    }
    _edgeColors = [colors copy];
    NSMutableArray *opaque = [NSMutableArray arrayWithCapacity:colors.count];
    for (NSUInteger i = 0; i < colors.count; i++) [opaque addObject:(id)UIColor.blackColor.CGColor];
    _cardColors = [opaque copy];
    _fade.colors = _edgeColors;
    _fade.locations = stops;
    self.maskView = _mask;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(pictureChanged) name:SGRNowPlayingArtworkDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(pictureChanged) name:SGRPlayerMotionDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(playOrHold) name:UIApplicationDidBecomeActiveNotification object:nil];
    [center addObserver:self selector:@selector(resigning) name:UIApplicationWillResignActiveNotification object:nil];
    SGAddPlayerStateObserver(self);
    [self refresh:NO];
    return self;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self dropClip];
}

- (void)setFramed:(BOOL)framed {
    _framed = framed;
    self.maskView = framed ? nil : _mask;
    SGRShadowPlateIn(self, &kShadowKey).hidden = !framed;
    [self setNeedsLayout];
}

- (void)setQueueCard:(BOOL)card duration:(NSTimeInterval)duration {
    if (_queueCard == card) return;
    _queueCard = card;
    NSArray *from = ((CAGradientLayer *)_fade.presentationLayer).colors ?: _fade.colors;
    NSArray *to = card ? _cardColors : _edgeColors;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _fade.colors = to;
    [CATransaction commit];
    if (duration > 0 && !_framed) {
        CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"colors"];
        fade.fromValue = from;
        fade.toValue = to;
        fade.duration = duration;
        fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [_fade addAnimation:fade forKey:@"queueEdge"];
    } else [_fade removeAnimationForKey:@"queueEdge"];
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = _queueCard ? SGRRadiusArtwork : (_framed ? SGRPlayerCoverRadius() : 0);
    if (_framed) {
        SGRShadowPlate *shadow = SGRShadowPlateIn(self, &kShadowKey);
        if (shadow.cornerRadius != radius) shadow.cornerRadius = radius;
        shadow.frame = self.bounds;
    }
    for (UIView *picture in @[_still, _clip ?: _still]) {
        picture.layer.cornerRadius = radius;
        picture.layer.cornerCurve = kCACornerCurveContinuous;
    }
    _still.frame = self.bounds;
    _mask.frame = self.bounds;
    _clip.frame = self.bounds;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _clip.layer.sublayers.firstObject.frame = _clip.bounds;
    [CATransaction commit];
}

// On the next turn of the run loop: a skip lets the last clip go and brings the next in one after the other.
- (void)pictureChanged {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(takePicture) object:nil];
    [self performSelector:@selector(takePicture) withObject:nil afterDelay:0 inModes:@[NSRunLoopCommonModes]];
}

- (void)takePicture {
    [self refresh:YES];
}

- (void)refresh:(BOOL)animated {
    UIImage *poster = nil;
    NSURL *file = SGRPlayerMotionClip(&poster);
    [self showClip:file animated:animated];
    // Until the playing track's own picture is in, the last one stays.
    UIImage *picture = file ? poster : SGRNowPlayingArtwork(NULL, NULL);
    if (!picture || picture == _still.image) return;
    if (!animated) _still.image = picture;
    // On the field's clock, so the picture and the colors behind it change as one.
    else [UIView transitionWithView:_still duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve
                         animations:^{ self->_still.image = picture; } completion:nil];
}

#pragma mark - the clip

- (void)dropClip {
    [_looper disableLooping];
    [_player pause];
    _looper = nil;
    _player = nil;
    _file = nil;
}

- (void)showClip:(NSURL *)file animated:(BOOL)animated {
    if (file == _file || [file isEqual:_file]) return;
    UIView *last = _clip;
    [self dropClip];
    _clip = nil;
    if (last) {
        SGRAnimate(SGRMotionFade, ^{ last.alpha = 0; }, ^(BOOL finished) {
            [last removeFromSuperview];
        });
    }
    if (!file) return;
    _file = file;
    _player = [AVQueuePlayer new];
    _player.muted = YES;
    _player.preventsDisplaySleepDuringVideoPlayback = NO;
    _looper = [AVPlayerLooper playerLooperWithPlayer:_player templateItem:[AVPlayerItem playerItemWithURL:file]];
    _clip = [UIView new];
    _clip.clipsToBounds = YES;
    AVPlayerLayer *layer = [AVPlayerLayer playerLayerWithPlayer:_player];
    layer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    layer.masksToBounds = YES;
    [_clip.layer addSublayer:layer];
    [self addSubview:_clip];
    [self setNeedsLayout];
    if (animated) {
        _clip.alpha = 0;
        UIView *clip = _clip;
        SGRAnimate(SGRMotionFade, ^{ clip.alpha = 1; }, nil);
    }
    [self playOrHold];
}

- (void)playOrHold {
    if (self.window && UIApplication.sharedApplication.applicationState == UIApplicationStateActive && !SGPlayerState().isPaused) [_player play];
    else [_player pause];
}

// Told before the state says so.
- (void)resigning {
    [_player pause];
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self playOrHold];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self playOrHold];
}

@end
