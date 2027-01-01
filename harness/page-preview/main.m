// The settings pages that lead with a drawing of Spotify. Arguments: a page's name (pages(), below), and any of
//   verify        toggles every switch of the page and back, and writes what it found to tmp/verification.txt
//   part=<key>    scrolls the preview to what that row is about and leaves the switch as it is
//   at=<y>        scrolls the preview to that line of its page
//   flip=<title>  flips the switch of that name a second after the page is up
//   on=<key>, off=<key>   stores that setting before the page is made; several may be given
// Right to left: -AppleTextDirection YES -NSForceRightToLeftWritingDirection YES
//   tall          the whole drawing, without the settings page
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Shared/SettingsPreview/PagePreview.h"
#import "Shared/Player/PlayerSettings.h"
#import "Native/SettingsPreview/SpotifyPages.h"
#import "Native/Home/Home.h"
#import "Native/SettingsPreview/SpotifyPages.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Native/Playlist/Playlist.h"
#import "Native/Album/Album.h"
#import "Native/Artist/Artist.h"
#import "Native/Navbar/Navbar.h"
#import "Native/NowPlayingBar/NowPlayingBar.h"
#import "Native/Player/NowPlaying.h"
#import "Redesigned/SettingsPreview/RedesignedPages.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Library/Library.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Redesigned/Album/Album.h"
#import "Redesigned/Artist/Artist.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/Search/Search.h"

static NSDictionary<NSString *, UIViewController *(^)(void)> *pages(void) {
    return @{
        @"home": ^{ return SGHomeSettingsPage(); }, @"library": ^{ return SGLibrarySettingsPage(); }, @"playlist": ^{ return SGPlaylistSettingsPage(); },
        @"album": ^{ return SGAlbumSettingsPage(); }, @"artist": ^{ return SGArtistSettingsPage(); }, @"bar": ^{ return SGNowPlayingBarSettingsPage(); },
        @"tabs": ^{ return SGNavbarSettingsPage(); },
        @"player": ^{ return SGPageWithPreview(@"Player", nil, SGNativePlayerScreenSections(@[]), nil, ^(SGPreviewCanvas *page) { SGDrawPlayer(page); }); },
        @"lyrics": ^{ return SGPageWithPreview(@"Lyrics", nil, @[SGSection(nil, @[SGGlassLyricsRow(), SGOptionRow(@"Fill in censored words", nil, SGKeyLyricsFillWords)])], nil, ^(SGPreviewCanvas *page) { SGDrawLyrics(page); }); },
        @"lock": ^{ return SGLockScreenWidgetPage(); },
        @"rhome": ^{ return SGRHomeSettingsPage(); }, @"rlibrary": ^{ return SGRLibrarySettingsPage(); }, @"rplaylist": ^{ return SGRPlaylistSettingsPage(); },
        @"ralbum": ^{ return SGRAlbumSettingsPage(); }, @"rartist": ^{ return SGRArtistSettingsPage(); }, @"rtabs": ^{ return SGRNavbarSettingsPage(); },
        @"rsearch": ^{ return SGRSearchSettingsPage(@[
            SGHideRow(@"Search field in the tab bar", nil, SGRKeyBottomSearch), SGOptionRow(@"Scan codes", nil, SGRKeySearchSpotifyCodes),
            SGOptionRow(@"Top result in the cover's color", nil, SGRKeySearchResultColor), SGOptionRow(@"Top result card", nil, SGRKeySearchTopCard),
            SGOptionRow(@"Finish what you type", nil, SGRKeySearchCompletion)]); },
    };
}

@interface App : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation App {
    SGModPage *_page;
    NSMutableArray<NSString *> *_results;
    NSUInteger _failures;
}

// As SGModPage.m reads and stores a switch, one of Spotify's flags too.
static BOOL reads(SGModRow *row) {
    if (!row.flag) return SGFlag(row.key, row.defaultOn) != row.inverted;
    id forced = SGFlagOverride(row.key);
    return (forced && [forced boolValue] != row.forceOff) != row.inverted;
}
static void set(SGModRow *row, BOOL on) {
    if (row.flag) SGSetFlagOverride(row.key, on != row.inverted ? @(!row.forceOff) : nil);
    else SGSetEnabled(row.key, on != row.inverted);
}

// What a still picture of the page cannot show, or what nobody has seen Spotify draw.
static BOOL notDrawn(SGModRow *row) {
    return [@[@"Pull to refresh", @"Library settings", @"Library Pro", @"Top collaborators", @"Artist facts", @"Queue badge", @"Hold and drag to resize",
              @"Video in the mini player", @"Bar to cover art animation", @"Mini player transition animations", @"Sheet style player",
              @"Redesigned header", @"New progress slider", @"Expand the sticky header on tap", @"Animated covers on Home and Search"] containsObject:row.title];
}

- (void)check:(BOOL)ok text:(NSString *)text {
    if (!ok) _failures++;
    [_results addObject:[NSString stringWithFormat:@"%@ %@", ok ? @"PASS" : @"FAIL", text]];
}

static void after(NSTimeInterval wait, void (^block)(void)) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

// Every switch in turn: the page is drawn again, and the part is in the drawing with the switch on and not with it off.
- (void)verify:(NSArray<SGModRow *> *)rows from:(NSUInteger)index {
    SGPreviewPage *page = (SGPreviewPage *)_page;
    while (index < rows.count && !rows[index].key) index++;
    if (index >= rows.count) {
        NSString *report = [NSString stringWithFormat:@"%lu checks, %lu failures\n%@\n", (unsigned long)_results.count, (unsigned long)_failures, [_results componentsJoinedByString:@"\n"]];
        [report writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:@"verification.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        NSLog(@"%@", report);
        return;
    }
    SGModRow *row = rows[index];
    BOOL before = reads(row);
    SGPreviewCanvas *drawn = page.stage.canvas;
    set(row, !before);
    after(0.05, ^{
        SGPreviewCanvas *now = page.stage.canvas;
        [self check:now != drawn && reads(row) != before text:[NSString stringWithFormat:@"%@: drawn again", row.title]];
        [self check:[now knows:row.key] != notDrawn(row) text:[NSString stringWithFormat:@"%@: %@", row.title, notDrawn(row) ? @"nothing to draw" : @"has a place in the drawing"]];
        set(row, before);
        after(0.05, ^{
            [self check:page.stage.canvas != now && reads(row) == before text:[NSString stringWithFormat:@"%@: back as it was", row.title]];
            [self verify:rows from:index + 1];
        });
    });
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    NSArray<NSString *> *args = NSProcessInfo.processInfo.arguments;
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    for (NSString *key in [store persistentDomainForName:NSBundle.mainBundle.bundleIdentifier].allKeys) if ([key hasPrefix:@"spotifyglass"]) [store removeObjectForKey:key];
    NSString *name = @"home", *part = nil, *flip = nil;
    CGFloat at = -1;
    for (NSString *arg in args) {
        NSUInteger equals = [arg rangeOfString:@"="].location;
        NSString *verb = equals == NSNotFound ? arg : [arg substringToIndex:equals], *value = equals == NSNotFound ? nil : [arg substringFromIndex:equals + 1];
        if (pages()[arg]) name = arg;
        else if ([verb isEqualToString:@"part"]) part = value;
        else if ([verb isEqualToString:@"flip"]) flip = value;
        else if ([verb isEqualToString:@"at"]) at = value.doubleValue;
        else if ([verb isEqualToString:@"on"] || [verb isEqualToString:@"off"]) [store setBool:[verb isEqualToString:@"on"] forKey:value];
    }
    [store setBool:[name hasPrefix:@"r"] forKey:SGKeyRedesign];
    SGPrefsChanged();
    SGSetNavbarStock(@[@"Home", @"Search", @"Your Library", @"Create"]);
    SGRSetNavbarStock(@[@"Home", @"Search", @"Your Library", @"Create"]);

    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _page = (SGModPage *)pages()[name]();
    _results = [NSMutableArray array];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:_page];
    self.window.rootViewController = nav;
    [self.window makeKeyAndVisible];
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    for (SGModSection *section in _page.settingsSections) [rows addObjectsFromArray:section.rows];
    BOOL leads = [_page isKindOfClass:SGPreviewPage.class];
    after(1.2, ^{
        SGPreviewPage *page = (SGPreviewPage *)self->_page;
        if (leads && [args containsObject:@"tall"]) {
            SGPreviewCanvas *canvas = page.stage.canvas;
            UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(SGPreviewPageWidth, canvas.y)];
            UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
                [canvas.pageColor setFill];
                UIRectFill(CGRectMake(0, 0, SGPreviewPageWidth, canvas.y));
                [canvas drawViewHierarchyInRect:CGRectMake(0, 0, SGPreviewPageWidth, canvas.y) afterScreenUpdates:YES];
            }];
            [UIImagePNGRepresentation(image) writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:@"tall.png"] atomically:YES];
        }
        if (leads && part) [page.stage scrollTo:part animated:NO];
        if (leads && at >= 0) [page.stage scrollToY:at animated:NO];
        for (SGModRow *row in rows) if (flip && [row.title isEqualToString:flip]) set(row, !reads(row));
        if (leads && [args containsObject:@"verify"]) [self verify:rows from:0];
    });
    return YES;
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(App.class)); }
}
