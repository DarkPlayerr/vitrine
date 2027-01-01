// The section headings that stand in a label of Spotify's own at the size of every other page's, 22 and bold at the default
// text size (Home/HomeHeadings.x draws the others). Spotify's are its 20pt title font. Trees (9.1.90, 9.2.10):
//
//   Search's results ("Jump in: ...", "More results"):
//   Element_List.CollectionViewCell 402x31 > ... > UIView id=Components.UI.SectionHeadingSearch > UIView
//     > AutoLayoutStackView {16, 4} 370x23 > UIView > SPTEncoreLabel > UILabel
//   A profile's "Playlists", a podcast's sections:
//   UIView id=Section.Heading > UIStackView {16, 0} 370x40 > SPTEncoreLabel id=Section.Heading.Content.Title > UILabel
//   Live Events:
//   UIView id=Components.UI.EventsSectionHeadingHome > ... > Encore StackView, up to "Show all" > Encore StackView, as wide as
//     the title > SPTEncoreLabel id=Components.EventsSectionHeadingHome.Title > UILabel
//
// The row has room for the larger letters, so it is Spotify's own label that takes the font, about the middle it has.
//
// From iOS 26 the small name in the bar of a genre's page (HeaderView > UIView > SPTEncoreLabel), of Live Events and of a profile
// (HeaderNavigationBar > SPTEncoreLabel) is as large as a playlist's (SGRBarTitle.h), over Spotify's 15 pt.
// Threading: main thread only.
#import "Core/SGCore.h"
#import "SGRKit.h"

// How much taller than Spotify's label the letters' line may be.
static const CGFloat kOver = 6;

// The view whose far edge a heading's letters end at, or nil when the label is no heading.
static UIView *roomOf(UIView *label) {
    UIView *line = label.superview;
    NSString *identifier = label.accessibilityIdentifier;
    if ([identifier isEqualToString:@"Section.Heading.Content.Title"]) return line;
    if ([identifier isEqualToString:@"Components.EventsSectionHeadingHome.Title"]) return line.superview;
    return [line.superview.superview.superview.accessibilityIdentifier isEqualToString:@"Components.UI.SectionHeadingSearch"] ? line : nil;
}

static BOOL isBarName(UIView *label) {
    static Class bar, genre;
    static BOOL glass;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        glass = !SGBelowiOS26();
        bar = SGRSwiftClass(@"EncoreConsumerMobile_BaseKit", @"HeaderNavigationBar");
        genre = SGRSwiftClass(@"Browse_GenrePageImpl", @"HeaderView");
    });
    UIView *up = label.superview;
    return glass && up && ((bar && up.class == bar) || (genre && up.superview.class == genre));
}

// The label keeps the width Spotify gave it, and its letters their place in the middle of it.
static void sizeBarName(UIView *label) {
    UILabel *text = (UILabel *)label.subviews.firstObject;
    if (![text isKindOfClass:UILabel.class] || label.bounds.size.width < 1) return;
    UIFont *font = SGRFont(UIFontTextStyleHeadline, UIFontWeightSemibold, UIContentSizeCategoryExtraLarge);
    if (![text.font isEqual:font]) text.font = font;
    CGFloat height = MAX(label.bounds.size.height, ceil(font.lineHeight));
    CGRect frame = CGRectMake(0, (label.bounds.size.height - height) / 2, label.bounds.size.width, height);
    if (!CGRectEqualToRect(text.frame, frame)) text.frame = frame;
}

%hook SPTEncoreLabel
- (void)layoutSubviews {
    %orig;
    UIView *label = (UIView *)self, *room = roomOf(label);
    if (!room && isBarName(label)) sizeBarName(label);
    if (!room) return;
    UILabel *text = (UILabel *)label.subviews.firstObject;
    if (![text isKindOfClass:UILabel.class] || label.bounds.size.width < 1) return;
    BOOL rtl = SGRRightToLeft(label);
    CGRect place = [label convertRect:label.bounds toView:room];
    CGFloat most = rtl ? CGRectGetMaxX(place) : room.bounds.size.width - CGRectGetMinX(place);
    // Up to where Home's grow, in a row that has grown with them, and back to what they shrink to where the line is too long.
    UIFont *font = SGRFont(UIFontTextStyleTitle2, UIFontWeightBold, UIContentSizeCategoryAccessibilityMedium);
    UIFont *lower = SGRFont(UIFontTextStyleTitle2, UIFontWeightBold, UIContentSizeCategoryExtraExtraExtraLarge);
    if (font != lower && (font.lineHeight > label.bounds.size.height + kOver || [text.text sizeWithAttributes:@{NSFontAttributeName: font}].width > most)) font = lower;
    if (![text.font isEqual:font]) text.font = font;
    CGSize size = [text sizeThatFits:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)];
    CGFloat width = MIN(ceil(size.width), most);
    CGRect frame = CGRectMake(rtl ? label.bounds.size.width - width : 0, (label.bounds.size.height - ceil(size.height)) / 2, width, ceil(size.height));
    if (!CGRectEqualToRect(text.frame, frame)) text.frame = frame;
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
}
