// Redesign, iOS 26 and later: glass for the controls in Spotify's sheets. The system draws the sheets themselves there
// (glass while they rest short of full height, opaque once expanded), but not what Spotify puts in them: a bar's buttons
// stayed bare 12pt text, and Saved in's find field and Sort button flat grey boxes with 4pt corners, seen once it is
// expanded. Below iOS 26 SGRSheetPopups.x dresses the same sheets, pane and all.
//
//  - Cancel, Save and Done over Name & details, Saved in and Edit playlist: the HIG's symbols for them, a cross and a
//    checkmark, on glass circles of a bar's height, the checkmark's in the accent while it can be pressed (the prominent
//    style). Spotify's name stays what VoiceOver speaks. New playlist keeps its text, on a capsule: a plus there would read as
//    the plus of the rows under it. Edit playlist's are real bar items, which the system draws so itself.
//    Spotify's other buttons are as wide as their text and stand 16pt from the sheet's edge, so each moves until its glass
//    stands there, and a touch anywhere on the glass is the button's.
//  - Saved in's find field and Sort: a glass capsule in place of the grey.
//  - The Back of a menu's inner page (Spotify Code): a glass circle. Add to Playlist: a Close button, which it lacks.
//  - Name & details' fields: rounder corners and a placeholder that reads. Edit playlist's remove buttons: a wider touch.
// Rows, covers and the sheet's pane are left alone: content takes no glass, and an expanded sheet is opaque.
// Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"

static const CGFloat kBarHeight = 44, kBarPadding = 16;
static const CGFloat kFieldRadius = 10;

static char kBarGlassKey, kFieldGlassKey, kSortGlassKey;
// On a dressed button: how far past its own bounds its capsule reaches.
static char kReachKey;
// On a dressed button its symbol, and on its glass the tint it has.
static char kGlyphKey, kTintKey;

#pragma mark - the bar's buttons

// Spotify's content of an Encore button: the view it fades to 0.3 while the button is off, holding the stack of its label.
static UIView *contentOf(UIView *button) {
    for (UIView *view in button.subviews) {
        if (object_getClass(view) == UIView.class && view.subviews.count) return view;
    }
    return nil;
}

// The glass of a prominent button: the accent while it is on, plain while it is off. Written when that changes.
static void tintGlass(UIView *glass, UIColor *tint) {
    if (![glass isKindOfClass:UIVisualEffectView.class]) {   // Reduce Transparency's solid shape, painted on every pass
        if (tint) glass.backgroundColor = tint;
        return;
    }
    UIColor *held = objc_getAssociatedObject(glass, &kTintKey);
    if (held == tint || [held isEqual:tint]) return;
    objc_setAssociatedObject(glass, &kTintKey, tint, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIVisualEffect *effect = SGGlassEffect();
    if (tint && [effect respondsToSelector:@selector(setTintColor:)]) [(id)effect setValue:tint forKey:@"tintColor"];
    ((UIVisualEffectView *)glass).effect = effect;
}

static void showSymbol(UIView *button, UIView *glass, NSString *symbol, BOOL prominent) {
    UIView *content = contentOf(button);
    UIImageView *glyph = objc_getAssociatedObject(button, &kGlyphKey);
    if (!glyph) {
        glyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol withConfiguration:
            [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightMedium]]];
        glyph.contentMode = UIViewContentModeCenter;
        glyph.isAccessibilityElement = NO;
        objc_setAssociatedObject(button, &kGlyphKey, glyph, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        // Larger on a long press at the large text sizes, as the system does for a bar's symbols.
        button.showsLargeContentViewer = YES;
        button.largeContentTitle = button.accessibilityLabel;
        button.largeContentImage = glyph.image;
        [button addInteraction:[UILargeContentViewerInteraction new]];
    }
    if (glyph.superview != content) [content addSubview:glyph];
    for (UIView *view in content.subviews) if (view != glyph && view.alpha != 0) view.alpha = 0;
    CGRect frame = CGRectMake(CGRectGetMidX(content.bounds) - kBarHeight / 2, CGRectGetMidY(content.bounds) - kBarHeight / 2, kBarHeight, kBarHeight);
    if (!CGRectEqualToRect(glyph.frame, frame)) glyph.frame = frame;
    BOOL on = ![button isKindOfClass:UIControl.class] || ((UIControl *)button).enabled;
    UIColor *accent = prominent && on ? SGRAccent() : nil;
    UIColor *ink = accent ? SGRInkOnAccent(accent) : UIColor.whiteColor;
    if (![glyph.tintColor isEqual:ink]) glyph.tintColor = ink;
    tintGlass(glass, accent);
}

// `symbol` in place of the text, or nil for a button that keeps it.
static void dressBarButton(UIView *button, NSString *symbol, BOOL prominent) {
    CGSize size = button.bounds.size;
    if (button.hidden || size.width < 1 || size.height < 1) return;
    if (symbol && !contentOf(button)) symbol = nil;
    BOOL round = symbol || size.width <= size.height;   // an icon of Spotify's own, like a heading's Back
    CGFloat width = round ? kBarHeight : MAX(size.width + 2 * kBarPadding, kBarHeight);
    UIView *glass = SGRGlassCapsuleInside(button, &kBarGlassKey, CGSizeMake(width, kBarHeight), NO);
    if (!glass) return;
    if (symbol) showSymbol(button, glass, symbol, prominent);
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

// The buttons that are `bar`'s own subviews: the ones of a row deeper in the sheet (Manage) are not a bar's. Cancel stands at
// the leading edge and Save or Done at the trailing one; a button with an identifier of its own (New playlist) is neither.
static void dressBar(UIView *bar) {
    Class tertiary = tertiaryClass();
    if (!tertiary) return;
    BOOL rightToLeft = bar.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    for (UIView *view in bar.subviews) {
        if (![view isKindOfClass:tertiary]) continue;
        BOOL named = ![view.accessibilityIdentifier isEqualToString:@"Encore.Button.Tertiary"];
        BOOL leading = (view.center.x < CGRectGetMidX(bar.bounds)) != rightToLeft;
        dressBarButton(view, named ? nil : leading ? @"xmark" : @"checkmark", !leading);
    }
}

// Edit playlist's: Spotify gives them titles only.
static char kProminentKey;

// Prominent while it can be pressed. Spotify's bars tint everything white, the fill of the button and the mark on it both,
// so the mark brings its own color; off, it is a plain item with a faint mark, which Spotify's bar would draw in its green.
static void tintItem(UIBarButtonItem *item) {
    UIColor *accent = item.enabled ? SGRAccent() : nil;
    UIImage *mark = [UIImage systemImageNamed:@"checkmark"];
    item.style = accent ? UIBarButtonItemStyleDone : UIBarButtonItemStylePlain;   // Done: the prominent style's older name
    item.tintColor = accent;
    UIColor *ink = accent ? SGRInkOnAccent(accent) : [UIColor colorWithWhite:1 alpha:0.3];
    item.image = [mark imageWithTintColor:ink renderingMode:UIImageRenderingModeAlwaysOriginal];
}

static void dressItem(UIBarButtonItem *item, NSString *symbol, BOOL prominent) {
    if (!item.title.length || item.image) return;
    item.accessibilityLabel = item.title;
    item.image = [UIImage systemImageNamed:symbol];
    if (!prominent) return;
    objc_setAssociatedObject(item, &kProminentKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    tintItem(item);
}

static void editChrome(UIViewController *controller) {
    dressItem(controller.navigationItem.leftBarButtonItem, @"xmark", NO);
    dressItem(controller.navigationItem.rightBarButtonItem, @"checkmark", YES);
}

// Add to Playlist fills the screen and closes by a swipe only: a Close button in its bar, which is the system's. It presses
// the sheet's grabber, which is a button of Spotify's that closes the sheet.
static void addSongsChrome(UIViewController *controller) {
    UINavigationItem *item = controller.navigationItem;
    if (item.leftBarButtonItems.count || controller.navigationController.viewControllers.firstObject != controller) return;
    __weak UIViewController *weak = controller;
    item.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose primaryAction:
        [UIAction actionWithHandler:^(UIAction *action) {
            UIView *grabber = SGFirstView(SGRSheetPaneOf(weak.viewIfLoaded), ^BOOL(UIView *v) {
                return [v.accessibilityIdentifier isEqualToString:@"Components.UI.SheetPresentation.Grabber"];
            });
            if (grabber) SGRActivate(grabber);
            else [weak dismissViewControllerAnimated:YES completion:nil];
        }]];
}

// The heading of a menu's inner page (Spotify Code): its Back is a bar's.
static void headingChrome(UIView *heading) {
    for (UIView *view in heading.subviews) {
        if ([view.accessibilityIdentifier isEqualToString:@"Components.UI.ContextMenuHeading.BackButton"]) dressBarButton(view, nil, NO);
    }
}

// Name & details' two fields: the corners the system gives a field, and a placeholder that reads on the sheet's glass
// (Spotify's #B3B3B3 is 3.9:1 there).
static void fieldChrome(UIView *stack) {
    static char kNameKey, kTextKey;
    UIView *text = SGRFindByIdentifier(stack, @"PlaylistAnnotation.DescriptionTextView", &kTextKey);
    for (UIView *field in @[SGRFindByIdentifier(stack, @"PlaylistAnnotation.NameTextField", &kNameKey) ?: stack, text ?: stack]) {
        if (field == stack || field.layer.cornerRadius == kFieldRadius) continue;
        field.layer.cornerRadius = kFieldRadius;
        field.layer.cornerCurve = kCACornerCurveContinuous;
    }
    UIColor *ink = [UIColor colorWithWhite:1 alpha:0.8];
    for (UIView *view in text.subviews) {
        UILabel *label = [view.accessibilityIdentifier isEqualToString:@"Encore.Label"] ? (UILabel *)view.subviews.firstObject : nil;
        if ([label isKindOfClass:UILabel.class] && ![label.textColor isEqual:ink]) label.textColor = ink;
    }
}

// Name & details' bar is the first row of its stack.
static void detailsChrome(UIViewController *controller) {
    static char kStackKey;
    UIView *stack = SGRFindByIdentifier(controller.viewIfLoaded, @"EditPlaylistMetadataViewController", &kStackKey);
    fieldChrome(stack);
    if ([stack isKindOfClass:UIStackView.class]) dressBar(((UIStackView *)stack).arrangedSubviews.firstObject);
}

%group SGRSheetItems
%hook UIBarButtonItem
- (void)setEnabled:(BOOL)enabled {
    %orig;
    if (objc_getAssociatedObject(self, &kProminentKey)) tintItem((UIBarButtonItem *)self);
}
%end
%end

// A row's remove button is 20pt wide, 12pt from the cover, which is a button too: the gap is the remove button's.
%group SGRSheetRemove
%hook SGRSheetRemoveButton
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return CGRectContainsPoint(CGRectInset(((UIView *)self).bounds, -12, 0), point);
}
%end
%end

%group SGRSheetBarTouch
%hook SGRSheetBarButton
// Spotify fades the content of a button that goes on or off and lays nothing out.
- (void)setEnabled:(BOOL)enabled {
    %orig;
    if (!objc_getAssociatedObject(self, &kGlyphKey)) return;
    UIView *button = (UIView *)self;
    dispatch_async(dispatch_get_main_queue(), ^{ dressBar(button.superview); });
}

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
    %init(SGRSheetItems);
    Class removing = SGRSwiftClass(@"PlaylistEditing_EditPlaylistImpl", @"EditItemDeleteButton");
    if (removing) %init(SGRSheetRemove, SGRSheetRemoveButton = removing);
    SGRPassView(SGRPrivateSwiftClass(@"ContextMenu_ECMKit", @"HeadingView"), ^(UIView *v) { headingChrome(v); });
    SGRPassSwiftController(@"AssistedCuration_RecommendationsImpl", @"RecommendationsViewController", ^(UIViewController *c) { addSongsChrome(c); });
    SGRPassSwiftController(@"PlaylistEditing_EditPlaylistImpl", @"EditItemsViewController", ^(UIViewController *c) { editChrome(c); });
    SGRPassView(SGRPrivateSwiftClass(@"LegacyUI_ECMCoreKit", @"EncoreTextField"), ^(UIView *v) { findField(v); });
}
