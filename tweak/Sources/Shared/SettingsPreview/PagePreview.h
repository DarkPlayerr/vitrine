// The live preview that leads a settings page: the page of Spotify its rows are about, drawn whole and in one piece at an
// iPhone's own sizes, under a card that is a window onto it. A row that changes draws the page again and moves the window
// to the part it changed, so every feature of the settings page is in the one picture. A finger scrolls it too.
//
// The pages are drawn by the looks themselves (Native/, Redesigned/), from the parts here. What they show is made up but for
// the covers, the playing song on the player's and Home's shelf names on Home's, and nothing in it can be pressed.
//
// Threading: main thread only.
#import "Settings/SGModPage.h"

// Real covers and a photo (Shared/PreviewArtwork/SGPreviewArtwork.h), one album to a page so no two previews look alike.
typedef NS_ENUM(NSInteger, SGPreviewCover) {
    SGPreviewCoverStarboy, SGPreviewCoverAfterHours, SGPreviewCoverBeauty, SGPreviewCoverRadicalOptimism, SGPreviewCoverArtist,
    SGPreviewCoverMosaic,   // the four albums in a square, as Spotify draws a playlist with no picture of its own
};

extern const CGFloat SGPreviewPageWidth;   // 402, an iPhone 17 Pro's

@interface SGPreviewCanvas : UIView
- (instancetype)initWithRows:(NSArray<SGModRow *> *)rows;
// Whether the switch of the settings page with this key reads on, as its row shows it: a part that is shown is on.
- (BOOL)on:(NSString *)key;
// That row's title in the app language, which for a part of Spotify's is that part's own name.
- (NSString *)nameOf:(NSString *)key;
// Where the next part goes, from the page's top. The page is as tall as it says once drawn.
@property (nonatomic) CGFloat y;
// The line of the page at the window's top when the settings page opens: where most of its features start. The page's top until set.
@property (nonatomic) CGFloat opensAt;
// The page's color, which the card has behind and under it.
@property (nonatomic, strong) UIColor *pageColor;
// Set before anything is drawn, by a page whose settings choose them: the typeface, and what the glass is made of.
@property (nonatomic, copy) UIFont *(^typeface)(CGFloat size, BOOL bold);
@property (nonatomic, copy) UIVisualEffect *(^material)(void);

// The parts. Frames are in points from the leading edge and are mirrored right to left. Each is put in the box being drawn in.
- (void)in:(UIView *)box draw:(void (^)(void))parts;
- (void)unmirrored:(void (^)(void))parts;   // playback controls and what shows time, which run one way in every language
- (UILabel *)text:(NSString *)text at:(CGRect)frame size:(CGFloat)size bold:(BOOL)bold;   // white, at the leading edge
- (UILabel *)note:(NSString *)text at:(CGRect)frame size:(CGFloat)size;                   // in the gray of second lines
- (UILabel *)middle:(UILabel *)label;                                                     // centered, returned for a chain
- (UIImageView *)symbol:(NSString *)name at:(CGRect)frame size:(CGFloat)size color:(UIColor *)color;
- (UIView *)box:(UIColor *)color at:(CGRect)frame radius:(CGFloat)radius;
- (UIView *)fade:(NSArray<UIColor *> *)colors at:(CGRect)frame;                           // top to bottom
- (UIView *)cover:(SGPreviewCover)cover at:(CGRect)frame radius:(CGFloat)radius;
- (UIView *)blank:(NSString *)symbol color:(NSInteger)rgb at:(CGRect)frame radius:(CGFloat)radius;   // a cover with a glyph on one color
// The cover of the song the player has, or had last, and the songs' colors; a sample's with none.
- (UIView *)playingCoverAt:(CGRect)frame radius:(CGFloat)radius;
- (UIView *)picture:(UIImage *)image at:(CGRect)frame radius:(CGFloat)radius;
- (UIView *)glassAt:(CGRect)frame radius:(CGFloat)radius;                                 // what to draw in, on the system's glass
- (UIView *)disc:(NSString *)symbol at:(CGRect)frame size:(CGFloat)size color:(UIColor *)color fill:(UIColor *)fill;   // nil fill: glass
- (UIView *)chip:(NSString *)text at:(CGPoint)origin height:(CGFloat)height fill:(UIColor *)fill ink:(UIColor *)ink;   // as wide as its text; nil fill: glass
- (void)devicesAt:(CGRect)frame color:(UIColor *)color;                                   // Spotify's device button

// A slow zoom, for a cover that moves. Still with Reduce Motion.
- (void)move:(UIView *)cover;

// `view` is what the row with this key is about: where the window goes, and what is ringed there.
- (void)mark:(UIView *)view as:(NSString *)key;
// The part is off: the window goes to where it would stand, and nothing is ringed.
- (void)gone:(NSString *)key at:(CGFloat)y;
- (BOOL)knows:(NSString *)key;   // marked, on or off: a row that is not has nothing in the drawing
@end

UIColor *SGPreviewColorOf(UIImage *cover);   // its mean color, bright enough to tint a control

typedef void (^SGPreviewDrawing)(SGPreviewCanvas *page);

// The card, and the window in it: no taller than the page is.
@interface SGPreviewStage : UIView
@property (nonatomic, readonly) SGPreviewCanvas *canvas;
// A view the page is drawn over and that stays when it is drawn again (the player's moving background), in page points.
@property (nonatomic, strong) UIView *backdrop;
@property (nonatomic) CGFloat tallest;
- (void)show:(SGPreviewCanvas *)canvas animated:(BOOL)animated;
- (void)scrollTo:(NSString *)key animated:(BOOL)animated;
- (void)scrollToY:(CGFloat)y animated:(BOOL)animated;   // puts that line of the page at the window's top
- (UIView *)partFor:(NSString *)key;                     // nil when it is off or too tall to ring
@end

@interface SGPreviewPage : SGModPage
@property (nonatomic, copy) SGPreviewDrawing drawing;
@property (nonatomic, readonly) SGPreviewStage *stage;
@property (nonatomic, copy) NSString *(^alsoReads)(void);   // what the drawing follows that no row reads
@property (nonatomic) CGFloat tallest;        // of the card, for a picture that is one scene; 0 for every other page's
- (void)redraw:(BOOL)animated;
// A row reads something new: draws the page again and goes to its part.
- (void)rowChanged:(SGModRow *)row;
@end

UIViewController *SGPageWithPreview(NSString *title, NSString *intro, NSArray<SGModSection *> *sections, NSString *footer, SGPreviewDrawing drawing);
