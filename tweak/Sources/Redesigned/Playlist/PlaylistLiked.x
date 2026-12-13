// Playlist redesign: Liked Songs' cover. Spotify's header for it has no artwork, so it is short and the page
// stood black under a bare title. Here the header is given the room a playlist's cover takes, and the picture
// Spotify shows for Liked Songs elsewhere, so PlaylistHeader.x can draw it as it draws any playlist's.
//
// The height is added where Spotify counts it. The header controller's -headerHeight is what
// SPTFreeTierPlaylistEncoreHeaderViewController's -update builds fullHeaderHeight and the header's constraints
// from, and what the list is inset by, so the collapse and the scroll position follow (read from the 9.2.4
// binary, 2026-12-13).
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Playlist.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import <substrate.h>

// How much further down a playlist's title sits than Liked Songs' on a 402pt screen (screenshots,
// 2026-12-13: 344pt and 129pt). The cover's square grows with the screen's width, and this with it.
static const CGFloat kCoverRoom = 215, kCoverRoomWidth = 402, kMaxCoverRoom = 260;

BOOL SGRPlaylistModelIsLiked(id model) {
    SEL sel = NSSelectorFromString(@"formatListType");
    if (![model respondsToSelector:sel]) return NO;
    id type = ((id (*)(id, SEL))objc_msgSend)(model, sel);
    return [type isKindOfClass:NSString.class] && [type isEqualToString:@"liked-songs"];
}

#pragma mark - the artwork

// Spotify's own picture for Liked Songs. The app bundles it only in the widget extension, 192px at most.
static NSString *const kArtworkURL = @"https://misc.scdn.co/liked-songs/liked-songs-640.png";

static UIImage *sArtwork;
static NSDate *sAsked;
static NSMutableArray<void (^)(void)> *sWaiting;

static NSString *artworkPath(void) {
    return [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject
        stringByAppendingPathComponent:@"SGR-liked-songs-640.png"];
}

UIImage *SGRLikedArtwork(void (^arrived)(void)) {
    if (sArtwork) return sArtwork;
    // The file is read once, before the first download: it is written only after sArtwork is set.
    if (!sAsked) sArtwork = [UIImage imageWithContentsOfFile:artworkPath()];
    if (sArtwork) return sArtwork;
    if (!sWaiting) sWaiting = [NSMutableArray array];
    // The header asks on every pass, so one block waits for each download.
    if (arrived && !sWaiting.count) [sWaiting addObject:[arrived copy]];
    if (sAsked && -sAsked.timeIntervalSinceNow < 60) return nil;
    sAsked = [NSDate date];
    [[NSURLSession.sharedSession dataTaskWithURL:[NSURL URLWithString:kArtworkURL]
                               completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        UIImage *image = data.length && data.length < 8 * 1024 * 1024 ? [UIImage imageWithData:data] : nil;
        if (!image) {
            SGLog(@"redesign playlist: no Liked Songs artwork, %@", error.localizedDescription ?: @"not a picture");
            // The next page to ask gets its own block in for the next download.
            dispatch_async(dispatch_get_main_queue(), ^{ [sWaiting removeAllObjects]; });
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            sArtwork = image;
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{ [data writeToFile:artworkPath() atomically:YES]; });
            NSArray<void (^)(void)> *waiting = [sWaiting copy];
            [sWaiting removeAllObjects];
            for (void (^block)(void) in waiting) block();
        });
    }] resume];
    return nil;
}

#pragma mark - the header's height

// Liked Songs' header controller is PlaylistHeaderController<CollectionSongs_PlaylistImpl.CSHeaderProviderConfig>,
// a Swift generic whose -headerHeight replaces the one of SPTFreeTierPlaylistEncoreBaseHeaderControllerImplementation,
// so a hook on the base class never ran (device, 2026-12-13). A generic's class is only certain to exist once an
// instance does, so it is hooked as the first one is made: before Spotify builds the header's fixed heights from
// it, which it does before the page's model says "liked-songs". So the class alone says it is Liked Songs.
static CGFloat (*sOrigHeaderHeight)(id, SEL);
// What Spotify made the header's content, and what is added to it.
static CGFloat sBaseHeight, sRoom;

static BOOL isCollectionSongs(Class cls) {
    return strstr(class_getName(cls), "CollectionSongs_PlaylistImpl") != NULL;
}

static CGFloat likedHeaderHeight(id self, SEL _cmd) {
    CGFloat height = sOrigHeaderHeight(self, _cmd);
    // The hook reaches every playlist's controller, not only the class it was put on (device, 2026-12-13: a
    // playlist of the user's own grew by the room too).
    if (!isCollectionSongs(object_getClass(self))) return height;
    CGSize screen = UIScreen.mainScreen.bounds.size;
    CGFloat room = MIN(kMaxCoverRoom, kCoverRoom + MIN(screen.width, screen.height) - kCoverRoomWidth);
    static BOOL logged;
    if (!logged) {
        logged = YES;
        SGLog(@"redesign playlist: Liked Songs header %.0f -> %.0f for its cover", height, height + room);
    }
    sBaseHeight = height;
    sRoom = room;
    return height + room;
}

#pragma mark - what Spotify counts without asking

// Swift in the header builds fixed height constraints from the old number without asking -headerHeight: on
// HeaderLayout the content's and the content's plus the find bar's, and on HeaderContentLayout the content's
// (device, 2026-12-13: 238, 310, 238). Left alone the header's content stops 72pt short and the find bar shows
// at rest. Each is given the same room; one already raised matches neither number.
static void addRoom(UIView *view, CGFloat bar) {
    for (NSLayoutConstraint *c in view.constraints) {
        if (c.firstAttribute != NSLayoutAttributeHeight || c.secondItem) continue;
        if (fabs(c.constant - sBaseHeight) < 0.5 || fabs(c.constant - (sBaseHeight + bar)) < 0.5) c.constant += sRoom;
    }
}

static char kBarKey;

// Spotify shows the find bar by the old height too, so here it follows the list: hidden at rest, in as the page
// is pulled down. Its holder's alpha, which Spotify does not write.
void SGRPlaylistLikedScrolled(UIScrollView *list) {
    NSHashTable *holder = objc_getAssociatedObject(list, &kBarKey);
    UIView *bar = holder.anyObject;
    if (!bar) return;
    CGFloat height = bar.bounds.size.height;
    if (height < 1) return;
    CGFloat pulled = SGRPlaylistLikedPull(list, height);
    CGFloat alpha = round(MIN(1, pulled / height) * 50) / 50;
    if (bar.alpha != alpha) bar.alpha = alpha;
}

// How far the list is pulled down past its rest, where the header's find bar is still above the screen.
CGFloat SGRPlaylistLikedPull(UIScrollView *list, CGFloat bar) {
    return MAX(0, -list.contentOffset.y - (list.adjustedContentInset.top - bar));
}

void SGRPlaylistLikedFit(UIView *layout, UIScrollView *list, UIView *bar) {
    if (!sRoom) return;
    CGFloat height = bar.bounds.size.height;
    addRoom(layout, height);
    for (UIView *v = layout.superview; v; v = v.superview) {
        if (!SGClassNamed(v.class, @"HeaderLayout")) continue;
        addRoom(v, height);
        break;
    }
    if (!list || !bar) return;
    NSHashTable *holder = objc_getAssociatedObject(list, &kBarKey);
    if (holder.anyObject != bar) {
        holder = [NSHashTable weakObjectsHashTable];
        [holder addObject:bar];
        objc_setAssociatedObject(list, &kBarKey, holder, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SGRPlaylistLikedScrolled(list);
}

%hook SPTFreeTierPlaylistEncoreBaseHeaderControllerImplementation
- (id)initWithRootUIElements:(id)elements imageLoader:(id)loader contentComponent:(long long)component
               hasCreatorRow:(BOOL)creator shouldSnapToGrid:(BOOL)snap useEditIconPlaceholder:(BOOL)placeholder {
    Class cls = [(id)self class];
    SEL sel = NSSelectorFromString(@"headerHeight");
    if (!sOrigHeaderHeight && isCollectionSongs(cls) && class_getInstanceMethod(cls, sel))
        MSHookMessageEx(cls, sel, (IMP)likedHeaderHeight, (IMP *)&sOrigHeaderHeight);
    return %orig;
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"SPTFreeTierPlaylistEncoreBaseHeaderControllerImplementation"]);
}
