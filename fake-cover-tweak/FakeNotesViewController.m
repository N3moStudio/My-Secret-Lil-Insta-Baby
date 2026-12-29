#import "FakeNotesViewController.h"

@interface FakeNoteCell : UITableViewCell
@property (nonatomic, strong) UILabel *noteTitleLabel;
@property (nonatomic, strong) UILabel *noteSnippetLabel;
@property (nonatomic, strong) UILabel *noteDateLabel;
@end

@implementation FakeNoteCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.accessoryType = UITableViewCellAccessoryNone;

        _noteTitleLabel = [[UILabel alloc] init];
        _noteTitleLabel.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightSemibold];
        _noteTitleLabel.textColor = UIColor.labelColor;
        _noteTitleLabel.numberOfLines = 1;
        _noteTitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _noteTitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
        [_noteTitleLabel setContentCompressionResistancePriority:UILayoutPriorityDefaultHigh forAxis:UILayoutConstraintAxisHorizontal];

        _noteDateLabel = [[UILabel alloc] init];
        _noteDateLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightRegular];
        _noteDateLabel.textColor = UIColor.secondaryLabelColor;
        _noteDateLabel.textAlignment = NSTextAlignmentRight;
        _noteDateLabel.translatesAutoresizingMaskIntoConstraints = NO;
        [_noteDateLabel setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [_noteDateLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

        _noteSnippetLabel = [[UILabel alloc] init];
        _noteSnippetLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightRegular];
        _noteSnippetLabel.textColor = UIColor.secondaryLabelColor;
        _noteSnippetLabel.numberOfLines = 2;
        _noteSnippetLabel.translatesAutoresizingMaskIntoConstraints = NO;

        [self.contentView addSubview:_noteTitleLabel];
        [self.contentView addSubview:_noteDateLabel];
        [self.contentView addSubview:_noteSnippetLabel];

        [NSLayoutConstraint activateConstraints:@[
            [_noteTitleLabel.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:10.0],
            [_noteTitleLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:20.0],
            [_noteDateLabel.firstBaselineAnchor constraintEqualToAnchor:_noteTitleLabel.firstBaselineAnchor],
            [_noteDateLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:_noteTitleLabel.trailingAnchor constant:8.0],
            [_noteDateLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-20.0],
            [_noteSnippetLabel.topAnchor constraintEqualToAnchor:_noteTitleLabel.bottomAnchor constant:3.0],
            [_noteSnippetLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:20.0],
            [_noteSnippetLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-20.0],
            [_noteSnippetLabel.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-10.0]
        ]];
    }
    return self;
}

@end

@interface FakeNotesViewController () <UIGestureRecognizerDelegate>
@property (nonatomic, copy) NSArray<NSDictionary *> *sections;
@property (nonatomic, assign) BOOL cornerGestureAdded;
@end

@implementation FakeNotesViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Notes";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;

    self.sections = @[
        @{
            @"title": @"Today",
            @"notes": @[
                @{@"title": @"Groceries", @"snippet": @"Milk, eggs, bread, pasta", @"date": @"9:41 AM"},
                @{@"title": @"Homework", @"snippet": @"Chapter 4 questions - due Friday", @"date": @"8:12 AM"}
            ]
        },
        @{
            @"title": @"Previous 7 Days",
            @"notes": @[
                @{@"title": @"Weekend", @"snippet": @"Call grandma, movie night, return library books", @"date": @"Yesterday"},
                @{@"title": @"School project", @"snippet": @"Pick topic, make slides, print notes", @"date": @"Mon"},
                @{@"title": @"Ideas", @"snippet": @"Gift ideas for mom", @"date": @"Sun"}
            ]
        }
    ];

    // Match the yellow Notes controls on iOS 15+ (nav bar buttons inherit the
    // bar's tint, while button title colors come from the bar appearance).
    UINavigationController *nav = self.navigationController;
    if (nav) {
        UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
        [appearance configureWithDefaultBackground];
        appearance.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.labelColor};
        appearance.buttonAppearance.normal.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.systemYellowColor};
        nav.navigationBar.standardAppearance = appearance;
        nav.navigationBar.compactAppearance = appearance;
        nav.navigationBar.scrollEdgeAppearance = appearance;
        nav.navigationBar.tintColor = UIColor.systemYellowColor;
    }

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"Notes";
    titleLabel.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightSemibold];
    titleLabel.textColor = UIColor.labelColor;
    titleLabel.userInteractionEnabled = YES;
    titleLabel.accessibilityIdentifier = @"notes.title";
    [titleLabel sizeToFit];

    UITapGestureRecognizer *tripleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(unlock)];
    tripleTap.numberOfTapsRequired = 3;
    [titleLabel addGestureRecognizer:tripleTap];
    self.navigationItem.titleView = titleLabel;

    // Use a real (no-op) target/action so both buttons look enabled and yellow
    // instead of being greyed out by UIKit.
    UIBarButtonItem *folders = [[UIBarButtonItem alloc] initWithTitle:@"Folders"
                                                               style:UIBarButtonItemStylePlain
                                                              target:self
                                                              action:@selector(handleNoopTap)];
    folders.tintColor = UIColor.systemYellowColor;
    self.navigationItem.leftBarButtonItem = folders;

    UIBarButtonItem *compose = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCompose
                                                                            target:self
                                                                            action:@selector(handleNoopTap)];
    compose.tintColor = UIColor.systemYellowColor;
    compose.accessibilityLabel = @"Compose";
    self.navigationItem.rightBarButtonItem = compose;

    UISearchController *search = [[UISearchController alloc] initWithSearchResultsController:nil];
    search.obscuresBackgroundDuringPresentation = NO;
    search.searchBar.placeholder = @"Search";
    self.navigationItem.searchController = search;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;

    self.tableView.accessibilityIdentifier = @"notes.table";
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 68.0;
    self.tableView.separatorInset = UIEdgeInsetsMake(0.0, 20.0, 0.0, 20.0);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];

    UINavigationBar *bar = self.navigationController.navigationBar;
    if (!self.cornerGestureAdded && bar) {
        UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self
                                                                                           action:@selector(handleCornerHold:)];
        hold.minimumPressDuration = 1.2;
        hold.cancelsTouchesInView = NO;
        hold.delegate = self;
        [bar addGestureRecognizer:hold];
        self.cornerGestureAdded = YES;
    }
}

- (void)handleNoopTap {
    // Folders and Compose are part of the cover and intentionally do nothing.
}

- (void)handleCornerHold:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) return;

    UIView *bar = gesture.view;
    if (!bar) return;

    CGPoint point = [gesture locationInView:bar];
    if (point.x >= bar.bounds.size.width - 90.0) {
        [self unlock];
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return YES;
}

- (void)unlock {
    if (self.onUnlock) self.onUnlock();
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return (NSInteger)self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSArray *notes = self.sections[(NSUInteger)section][@"notes"];
    return (NSInteger)notes.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.sections[(NSUInteger)section][@"title"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"FakeNoteCell";
    FakeNoteCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) {
        cell = [[FakeNoteCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
    }

    NSDictionary *note = self.sections[(NSUInteger)indexPath.section][@"notes"][(NSUInteger)indexPath.row];
    cell.noteTitleLabel.text = note[@"title"];
    cell.noteSnippetLabel.text = note[@"snippet"];
    cell.noteDateLabel.text = note[@"date"];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

@end
