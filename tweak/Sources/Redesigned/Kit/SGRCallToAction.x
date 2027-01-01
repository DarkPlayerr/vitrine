// Redesign: Spotify's outlined capsule buttons (LegacyUI_ECMCoreKit.CallToActionButton: Follow on an artist row in Search
// and on the artist's About card, See more under the artist's popular tracks) are a 1 pt white ring on nothing, the one
// control of Spotify's own look left on those pages. Here the ring goes. From iOS 26 the button is a flat capsule, as the
// circles beside Play are (SGRFlatCapsule); before it, it stands on a glass capsule, as the chips do (SGRChips.h). A button
// Spotify fills (a solid call to action) keeps its paint. On 9.2.10 the artist page's are Encore's outlined buttons
// instead, which Artist/ArtistAbout.x fills the same way.
//
// Tree: CallToActionButton 72.5x34, r=17, clips, layer.borderWidth 1, background clear, a UIButtonLabel inside it.
// Spotify sets the ring again as the button changes state, with a layout, so every pass of the button's takes it off
// again.
// Threading: main thread only.
#import "Core/SGCore.h"
#import "SGRChips.h"
#import "SGRPass.h"
#import "SGRRestyle.h"

static char kRingGlassKey, kOutlinedKey;

static void dressOutlined(UIView *button) {
    if (!button.window || button.bounds.size.height < 1) return;
    // A button Spotify fills (a reused cell's, given a solid call to action) is no outlined one any more: its paint stays
    // and the glass goes. The fill this file takes off is never a visible one, so this is Spotify's.
    if (SGIsVisibleColor(button.layer.backgroundColor) && !SGRIsFlatCapsule(button)) {
        if (objc_getAssociatedObject(button, &kOutlinedKey)) {
            objc_setAssociatedObject(button, &kOutlinedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            UIView *glass = objc_getAssociatedObject(button, &kRingGlassKey);
            if (glass && !glass.hidden) glass.hidden = YES;
        }
        return;
    }
    BOOL ringed = button.layer.borderWidth > 0 && !SGIsVisibleColor(button.layer.backgroundColor);
    if (!ringed && !objc_getAssociatedObject(button, &kOutlinedKey)) return;
    objc_setAssociatedObject(button, &kOutlinedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!SGBelowiOS26()) {
        SGRFlatCapsule(button, NO);
        return;
    }
    if (button.layer.borderWidth > 0) button.layer.borderWidth = 0;
    SGRGlassChip(button, button, NO, &kRingGlassKey);
}

%ctor {
    if (!SGRedesignedUI()) return;
    Class button = SGRSwiftClass(@"LegacyUI_ECMCoreKit", @"CallToActionButton");
    if (button) SGRPassView(button, ^(UIView *v) { dressOutlined(v); });
    else SGLog(@"class LegacyUI_ECMCoreKit.CallToActionButton not found, outlined buttons keep Spotify's ring");
}
