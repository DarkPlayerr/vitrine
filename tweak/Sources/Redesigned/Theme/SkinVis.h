// The visualizations of the three retro player styles, drawn from what Spotify plays (Player/SGRSpectrum.h). Frames are
// drawn off the main thread into a small picture and handed to the layer, 30 a second while the style is moving; held
// still, the view keeps its last frame and reads no sound. Main thread only.
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, SGRVisKind) {
    SGRVisAnalyzer,   // Classic Amp: stacked green to red segments
    SGRVisScope,      // Classic Amp: the waveform in dots
    SGRVisBars,       // tall bars with falling caps
    SGRVisWaves,      // the waveform, mirrored and layered
    SGRVisVortex,     // rings that turn and drift outward
    SGRVisWater,      // light on water
    SGRVisAlchemy,    // a crown of spikes with falling trails
};

@interface SGRSkinVis : UIView
@property (nonatomic) SGRVisKind kind;
@property (nonatomic) BOOL moving;
@end
