#import "PlayerMenuEditor.h"
#import "Player.h"
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/ContextMenu/ContextMenu.h"
#import "Redesigned/ContextMenu/SGRContextMenuRows.h"

@interface SGRMenuChoice : NSObject
@property (nonatomic, copy) NSString *key, *title;
@property (nonatomic, strong) UIImage *image;
@end
@implementation SGRMenuChoice
@end

static SGRMenuChoice *choice(NSString *key, NSString *title, UIImage *image) {
    SGRMenuChoice *item = [SGRMenuChoice new];
    item.key = key;
    item.title = title;
    item.image = image ?: [UIImage systemImageNamed:@"arrow.up.forward"];
    return item;
}

static NSArray<SGRMenuChoice *> *controls(void) {
    return @[
        choice(SGRKeyHidePlayerMenuSpeed, SGL(@"Speed"), [UIImage systemImageNamed:@"speedometer"]),
        choice(SGRKeyHidePlayerMenuPitch, SGL(@"Pitch"), [UIImage systemImageNamed:@"tuningfork"]),
        choice(SGRKeyHidePlayerMenuBackground, SGL(@"Customize Player"), [UIImage systemImageNamed:@"paintbrush"]),
        choice(SGRKeyHidePlayerMenuLyricsSource, SGL(@"Lyrics Source"), [UIImage systemImageNamed:@"quote.bubble"]),
        choice(SGRKeyHidePlayerMenuLyricsOffset, SGL(@"Lyrics Timing"), [UIImage systemImageNamed:@"clock"]),
    ];
}

static NSArray<SGRMenuChoice *> *shortcuts(void) {
    NSMutableArray *items = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for (NSString *number in @[@"36", @"38"]) {
        NSString *title = SGRGoTitle(number), *key = SGRPinKey(title);
        [items addObject:choice(key, SGL(title), [UIImage systemImageNamed:[number isEqualToString:@"36"] ? @"square.stack" : @"music.mic"])];
        [seen addObject:key];
    }
    [items addObject:choice(SGRPlaylistKey, SGL(@"Go to playlist"), [UIImage systemImageNamed:@"music.note.list"])];
    [seen addObject:SGRPinKey(@"Go to playlist")];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    for (NSString *kind in @[@"track", @"episode", @"dj"]) {
        NSString *cache = [@"spotifyglass.redesign.player.menuRows." stringByAppendingString:kind];
        for (NSArray *group in [defaults arrayForKey:cache]) {
            if (![group isKindOfClass:NSArray.class]) continue;
            for (NSDictionary *row in group) {
                if (![row isKindOfClass:NSDictionary.class] || SGRGoTitle(row[@"identifier"])) continue;
                NSString *title = row[@"title"];
                if (![title isKindOfClass:NSString.class] || !title.length) continue;
                NSString *key = SGRPinKey(title);
                if ([seen containsObject:key]) continue;
                [seen addObject:key];
                [items addObject:choice(key, title, SGRContextMenuStoredGlyph(title, row))];
            }
        }
    }
    // A pin from a different playback context must remain removable.
    for (NSString *key in defaults.dictionaryRepresentation) {
        if ([key hasPrefix:SGRPinPrefix] && ![seen containsObject:key] && [defaults boolForKey:key])
            [items addObject:choice(key, [key substringFromIndex:SGRPinPrefix.length], nil)];
    }
    return items;
}

@interface SGRMenuEditorPage : SGPage
@end

@implementation SGRMenuEditorPage {
    BOOL _shortcuts;
    NSArray<SGRMenuChoice *> *_choices;
    NSArray<NSArray<SGRMenuChoice *> *> *_sections;
    UIView *_header, *_glass;
    UIScrollView *_preview;
    UIStackView *_lines;
    CGFloat _previewHeight;
}

- (instancetype)initWithShortcuts:(BOOL)showShortcuts {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    _shortcuts = showShortcuts;
    self.title = showShortcuts ? SGL(@"Shortcuts") : SGL(@"Controls");
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _choices = _shortcuts ? shortcuts() : controls();
    _header = [UIView new];
    _header.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _header.accessibilityElementsHidden = YES;
    static char glassKey;
    _glass = SGGlassFor(_header, &glassKey);
    _preview = [UIScrollView new];
    _lines = [UIStackView new];
    _lines.axis = UILayoutConstraintAxisVertical;
    _lines.distribution = UIStackViewDistributionFillEqually;
    [_preview addSubview:_lines];
    _preview.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [_header addSubview:_preview];
    [self rebuild];
}

// The edited section of the dropdown, with the same combined sound row as the player.
- (void)rebuild {
    NSMutableArray *active = [NSMutableArray array], *available = [NSMutableArray array];
    for (SGRMenuChoice *item in _choices) {
        BOOL on = _shortcuts ? SGRShortcutOn(item.key) : !SGHidden(item.key);
        [(on ? active : available) addObject:item];
    }
    _sections = @[active, available];
    NSMutableArray *rows = [active mutableCopy];
    if (!_shortcuts) {
        BOOL speed = !SGHidden(SGRKeyHidePlayerMenuSpeed), pitch = !SGHidden(SGRKeyHidePlayerMenuPitch);
        if (speed || pitch) {
            NSString *title = speed ? (pitch ? @"Speed, Pitch & Reverb" : @"Speed & Reverb") : @"Pitch & Reverb";
            [rows replaceObjectsInRange:NSMakeRange(0, speed + pitch) withObjectsFromArray:@[
                choice(nil, SGL(title), [UIImage systemImageNamed:@"slider.horizontal.3"])
            ]];
        }
    }
    [rows addObject:choice(nil, SGL(@"More"), [UIImage systemImageNamed:@"ellipsis.circle"])];
    for (UIView *view in _lines.arrangedSubviews) [view removeFromSuperview];
    for (SGRMenuChoice *item in rows) {
        UIImageView *icon = [[UIImageView alloc] initWithImage:[item.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
        icon.tintColor = UIColor.whiteColor;
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [icon.widthAnchor constraintEqualToConstant:18].active = YES;
        [icon.heightAnchor constraintEqualToConstant:18].active = YES;
        UILabel *label = [UILabel new];
        label.font = SGCappedFont(SGTitleFont(), 16);
        label.textColor = UIColor.whiteColor;
        label.text = item.title;
        UIStackView *line = [[UIStackView alloc] initWithArrangedSubviews:@[icon, label]];
        line.alignment = UIStackViewAlignmentCenter;
        line.spacing = 12;
        if (item == rows.lastObject) {
            UIImageView *arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.forward"]];
            arrow.tintColor = SGGrey();
            arrow.contentMode = UIViewContentModeScaleAspectFit;
            [arrow.widthAnchor constraintEqualToConstant:10].active = YES;
            [line addArrangedSubview:arrow];
        }
        [_lines addArrangedSubview:line];
    }
    _previewHeight = 36 * rows.count;
    [self fitPreview];
    [self.tableView reloadData];
}

- (void)fitPreview {
    CGFloat width = self.tableView.bounds.size.width;
    CGFloat card = MIN(264, MAX(0, width - 48)), height = MIN(_previewHeight, 180);
    CGRect frame = CGRectMake(0, 0, width, height + 32);
    // UITableView resizes its header before the first layout. Its children still need their own frames.
    CGRect pane = CGRectMake(floor((width - card) / 2), 16, card, height + 12);
    if (!CGRectEqualToRect(_glass.frame, pane)) {
        _glass.frame = pane;
        SGShapeGlass(_glass, 22, NO);
        _preview.frame = CGRectInset(_glass.frame, 0, 6);
    }
    if (!CGSizeEqualToSize(_header.bounds.size, frame.size) || !self.tableView.tableHeaderView) {
        _header.frame = frame;
        self.tableView.tableHeaderView = _header;
    }
    CGSize size = CGSizeMake(card, _previewHeight);
    if (!CGSizeEqualToSize(_preview.contentSize, size)) {
        _preview.contentSize = size;
        _lines.frame = CGRectInset((CGRect){CGPointZero, size}, 16, 0);
    }
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    [self fitPreview];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 2; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return _sections[section].count; }
- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return _sections[section].count ? SGSectionHeader(table, section ? @"Add" : @"Selected") : nil;
}
- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return _sections[section].count ? SGSectionHeaderHeight() : CGFLOAT_MIN;
}
- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section { return CGFLOAT_MIN; }

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"menuChoice");
    SGRMenuChoice *item = _sections[path.section][path.row];
    SGFillCell(cell, item.title, nil, nil, nil);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    content.image = [item.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    content.imageProperties.tintColor = UIColor.whiteColor;
    content.imageProperties.maximumSize = CGSizeMake(20, 20);
    content.imageProperties.reservedLayoutSize = CGSizeMake(24, 24);
    cell.contentConfiguration = content;
    UIImageView *mark = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:path.section ? @"plus.circle.fill" : @"minus.circle.fill"
                                                withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:21]]];
    mark.tintColor = path.section ? SGAccentMark() : SGRed();
    cell.accessoryView = mark;
    cell.accessibilityTraits = UIAccessibilityTraitButton;
    cell.accessibilityLabel = item.title;
    cell.accessibilityHint = path.section ? SGL(@"Add") : SGL(@"Remove");
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    SGRMenuChoice *item = _sections[path.section][path.row];
    SGSetEnabled(item.key, _shortcuts ? path.section == 1 : path.section == 0);
    [self rebuild];
}
@end

UIViewController *SGRPlayerMenuEditor(BOOL shortcuts) {
    return [[SGRMenuEditorPage alloc] initWithShortcuts:shortcuts];
}
