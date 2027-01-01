// Redesign, iOS 26 and later: glass for the controls in Spotify's sheets. The system draws the sheets themselves there
// (glass while they rest short of full height, opaque once expanded), but not what Spotify puts in them: a bar's buttons
// stayed bare 12pt text, and Saved in's find field and Sort button flat grey boxes with 4pt corners, seen once it is
// expanded. Below iOS 26 SGRSheetPopups.x dresses the same sheets, pane and all.
//
//  - Cancel and Save over Name & details, Cancel, Done and New playlist over Saved in: a glass capsule of a bar's height, as
//    the system gives the same buttons over Edit playlist. Spotify's buttons are as wide as their text and stand 16pt from the
//    sheet's edge, so each moves in by the capsule's padding, and a touch anywhere on the capsule is the button's.
//  - Saved in's find field and Sort: a glass capsule in place of the grey.
// Rows, covers and the sheet's pane are left alone: content takes no glass, and an expanded sheet is opaque.
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"

static const CGFloat kBarHeight = 44, kBarPadding = 16;

static char kBarGlassKey, kFieldGlassKey, kSortGlassKey;
// On a dressed button: how far past its own bounds its capsule reaches.
static char kReachKey;

#pragma mark - the bar's buttons

static void dressBarButton(UIView *button) {
    CGSize size = button.bounds.size;
    if (button.hidden || size.width < 1 || size.height < 1) return;
    CGFloat width = MAX(size.width + 2 * kBarPadding, kBarHeight);
    if (!SGRGlassCapsuleInside(button, &kBarGlassKey, CGSizeMake(width, kBarHeight), NO)) return;
    CGFloat reach = (width - size.width) / 2;
    NSValue *held = objc_getAssociatedObject(button, &kReachKey);
    CGSize past = CGSizeMake(reach, MAX(0, (kBarHeight - size.height) / 2));
    if (!held || !CGSizeEqualToSize(held.CGSizeValue, past))
        objc_setAssociatedObject(button, &kReachKey, [NSValue valueWithCGSize:past], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // In from the edge it stands at, whichever side the language puts it on. The centre is where the layout put it, the
    // transform left out.
    CGFloat in = button.center.x < CGRectGetMidX(button.superview.bounds) ? reach : -reach;
    CGAffineTransform move = CGAffineTransformMakeTranslation(in, 0);
    if (!CGAffineTransformEqualToTransform(button.transform, move)) button.transform = move;
}

static Class tertiaryClass(void) {
    static Class cls;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cls = NSClassFromString(@"_TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button8Tertiary"); });
    return cls;
}

// The buttons that are `bar`'s own subviews: the ones of a row deeper in the sheet (Manage) are not a bar's.
static void dressBar(UIView *bar) {
    Class tertiary = tertiaryClass();
    if (!tertiary) return;
    for (UIView *view in bar.subviews) {
        if ([view isKindOfClass:tertiary]) dressBarButton(view);
    }
}

// Name & details' bar is the first row of its stack.
static void detailsChrome(UIViewController *controller) {
    static char kStackKey;
    UIView *stack = SGRFindByIdentifier(controller.viewIfLoaded, @"EditPlaylistMetadataViewController", &kStackKey);
    if ([stack isKindOfClass:UIStackView.class]) dressBar(((UIStackView *)stack).arrangedSubviews.firstObject);
}

%group SGRSheetBarTouch
%hook SGRSheetBarButton
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    NSValue *reach = objc_getAssociatedObject(self, &kReachKey);
    if (!reach) return %orig;
    CGSize past = reach.CGSizeValue;
    return CGRectContainsPoint(CGRectInset(((UIView *)self).bounds, -past.width, -past.height), point);
}
%end
%end

#pragma mark - Saved in's find bar

// The box beside the field is Sort with the grey around it, and while the field is typed into, Cancel with no grey and its
// text up to the box's edge: bare text, which a capsule would cut close.
static const CGFloat kSortPadding = 10;

static BOOL holdsPlainText(UIView *box) {
    for (UIView *view in box.subviews) {
        if ([view.accessibilityIdentifier isEqualToString:@"Components.Header.UI.Toolbar.Button"]) return CGRectGetMinX(view.frame) < kSortPadding;
    }
    return NO;
}

static void capsule(UIView *box, const void *key) {
    CGSize size = box.bounds.size;
    if (!box || size.width < 1 || size.height < 1) return;
    if (!SGRGlassCapsuleInside(box, key, size, NO)) return;
    if (box.layer.backgroundColor) box.backgroundColor = UIColor.clearColor;
    if (box.layer.cornerRadius != size.height / 2) box.layer.cornerRadius = size.height / 2;
    if (box.layer.cornerCurve != kCACornerCurveContinuous) box.layer.cornerCurve = kCACornerCurveContinuous;
}

// The same field stands over a playlist, which PlaylistHeader.x owns: only the one in a sheet is dressed here. Its own
// layout runs as it is focused and as it makes room for Cancel, so the capsule keeps its size.
static void findField(UIView *field) {
    if (![field.accessibilityIdentifier isEqualToString:@"Components.Header.UI.Toolbar.SearchField"] || !SGRSheetPaneOf(field)) return;
    capsule(field, &kFieldGlassKey);
    for (UIView *beside in field.superview.subviews) {
        if (![beside.accessibilityIdentifier isEqualToString:@"Components.Header.UI.Toolbar.ButtonContainer"]) continue;
        if (holdsPlainText(beside)) [(UIView *)objc_getAssociatedObject(beside, &kSortGlassKey) setHidden:YES];
        else capsule(beside, &kSortGlassKey);
    }
}

%ctor {
    if (!SGRedesignedUI() || SGBelowiOS26()) return;
    Class tertiary = tertiaryClass();
    if (tertiary) {
        %init(SGRSheetBarTouch, SGRSheetBarButton = tertiary);
        SGRPassSwiftController(@"PlaylistEditing_EditPlaylistImpl", @"EditPlaylistMetadataViewController", ^(UIViewController *c) { detailsChrome(c); });
        SGRPassView(SGRPrivateSwiftClass(@"PlaylistCuration_AddToPlaylistImpl", @"ATPContainerView"), ^(UIView *v) { dressBar(v); });
    } else SGLog(@"class Encore.Button.Tertiary not found, the sheets' bar buttons stay text");
    SGRPassView(SGRPrivateSwiftClass(@"LegacyUI_ECMCoreKit", @"EncoreTextField"), ^(UIView *v) { findField(v); });
}
