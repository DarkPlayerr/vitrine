// What the Gradient page offers and what the hooks read back, one entry per setting: the names, the
// key it is stored under and the index it falls back to; and the numbers behind the names, in the
// same order as the names themselves, for the page (HomeGradient.x) and the settings' picture of it.
#import "Core/SGCore.h"
#import "Home.h"

static NSDictionary *choiceDef(SGHomeChoice choice) {
    static NSDictionary<NSNumber *, NSDictionary *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = @{
            // The names of kTints below, and the custom color's. Eight rotations of the green the wash was born as, at the same depth and saturation
            // around the wheel, so each of them sits behind white text the way the green does.
            @(SGHomeChoiceTint): @{
                @"key": @"spotifyglass.homeGradientTint",
                @"default": @0,
                @"names": @[@"Spotify green", @"Teal", @"Blue", @"Indigo", @"Purple", @"Pink",
                            @"Red", @"Amber", @"Custom"],
            },
            @(SGHomeChoiceStrength): @{
                @"key": @"spotifyglass.homeGradientStrength",
                @"default": @1,
                @"names": @[@"Subtle", @"Medium", @"Bold"],
            },
            @(SGHomeChoiceHeight): @{
                @"key": @"spotifyglass.homeGradientHeight",
                @"default": @1,
                @"names": @[@"Short", @"Medium", @"Tall", @"The whole screen"],
            },
        };
    });
    return table[@(choice)] ?: table[@(SGHomeChoiceTint)];
}

NSArray<NSString *> *SGHomeChoiceNames(SGHomeChoice choice) {
    return choiceDef(choice)[@"names"];
}

NSString *SGHomeChoiceKey(SGHomeChoice choice) {
    return choiceDef(choice)[@"key"];
}

NSInteger SGHomeChoiceDefault(SGHomeChoice choice) {
    return [choiceDef(choice)[@"default"] integerValue];
}

NSInteger SGHomeChoiceValue(SGHomeChoice choice) {
    NSDictionary *def = choiceDef(choice);
    NSInteger fallback = [def[@"default"] integerValue];
    NSInteger index = SGInt(def[@"key"], fallback);
    return index >= 0 && index < (NSInteger)[def[@"names"] count] ? index : fallback;
}

static const uint32_t kTints[SGHomeTintCustom] = {0x0B4110, 0x0B4138, 0x0B2B41, 0x160B41, 0x330B41, 0x410B2E, 0x410B10, 0x412A0B};

// The strongest channel taken to `top`, and the others with it, so the hue stays.
static uint32_t scaledTo(uint32_t rgb, CGFloat top) {
    uint32_t strongest = MAX(MAX((rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF), rgb & 0xFF), out = 0;
    if (!strongest) return rgb;
    for (int shift = 16; shift >= 0; shift -= 8) out |= (uint32_t)round(((rgb >> shift) & 0xFF) * top / strongest) << shift;
    return out;
}

static uint32_t customColor(void) {
    NSInteger rgb = SGInt(SGKeyHomeGradientCustom, -1);
    return rgb < 0 || rgb > 0xFFFFFF ? (uint32_t)SGHomeTintSwatch(0) : (uint32_t)rgb;
}

uint32_t SGHomeTint(NSInteger index) {
    if (index >= 0 && index < SGHomeTintCustom) return kTints[index];
    // As deep as the presets, however bright the color picked; a darker one stays as it is.
    uint32_t rgb = customColor();
    return MAX(MAX((rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF), rgb & 0xFF) > 0x41 ? scaledTo(rgb, 0x41) : rgb;
}

NSInteger SGHomeTintSwatch(NSInteger index) {
    return index >= 0 && index < SGHomeTintCustom ? scaledTo(kTints[index], 0xD8) : customColor();
}

// Each table is indexed by the choice of the same name above and is as long as that list of names.
//
// Sampled off the design: #0B4110 at the top of the screen, level behind the header, gone by 390pt,
// which is Medium at Medium.
static const CGFloat kStrengths[] = {0.62, 1.0, 1.45};
// 0 stands for the whole screen, which is only known once the page has been laid out.
static const CGFloat kHeights[] = {260, 390, 560, 0};

// Strength is the color itself taken up or down rather than its alpha, so that Subtle stays as
// saturated as Bold instead of washing out into the page behind it.
uint32_t SGHomeWashColor(void) {
    uint32_t rgb = SGHomeTint(SGHomeChoiceValue(SGHomeChoiceTint)), out = 0;
    CGFloat factor = kStrengths[SGHomeChoiceValue(SGHomeChoiceStrength)];
    for (int shift = 16; shift >= 0; shift -= 8) out |= (uint32_t)round(MIN(255.0, ((rgb >> shift) & 0xFF) * factor)) << shift;
    return out;
}

CGFloat SGHomeWashHeight(CGFloat screen) {
    CGFloat height = kHeights[SGHomeChoiceValue(SGHomeChoiceHeight)];
    return height > 0 ? height : screen;
}
