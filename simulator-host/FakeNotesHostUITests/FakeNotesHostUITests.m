#import <XCTest/XCTest.h>

@interface FakeNotesHostUITests : XCTestCase
@property (nonatomic, strong) XCUIApplication *app;
@end

@implementation FakeNotesHostUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
    self.app = [[XCUIApplication alloc] init];
    [self.app launch];
}

#pragma mark - Helpers

- (BOOL)waitForElement:(XCUIElement *)element timeout:(NSTimeInterval)timeout {
    NSPredicate *exists = [NSPredicate predicateWithFormat:@"exists == true"];
    XCTNSPredicateExpectation *expectation = [[XCTNSPredicateExpectation alloc] initWithPredicate:exists object:element];
    XCTWaiterResult result = [XCTWaiter waitForExpectations:@[expectation] timeout:timeout];
    return result == XCTWaiterResultCompleted;
}

- (XCUIElement *)requireElement:(XCUIElement *)element timeout:(NSTimeInterval)timeout description:(NSString *)description {
    XCTAssertTrue([self waitForElement:element timeout:timeout], @"%@ did not appear in time.\n%@", description, self.app.debugDescription);
    return element;
}

- (XCUIElement *)notesTitle {
    XCUIElement *title = self.app.staticTexts[@"notes.title"];
    [self requireElement:title timeout:20.0 description:@"The Notes title"];
    XCTAssertEqualObjects(title.label, @"Notes", @"The navigation title should read Notes.");
    return title;
}

- (BOOL)waitForUnlockedWithTimeout:(NSTimeInterval)timeout {
    XCUIElement *status = self.app.staticTexts[@"unlock.status"];
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"exists == true AND label == %@", @"UNLOCKED"];
    XCTNSPredicateExpectation *expectation = [[XCTNSPredicateExpectation alloc] initWithPredicate:predicate object:status];
    XCTWaiterResult result = [XCTWaiter waitForExpectations:@[expectation] timeout:timeout];
    return result == XCTWaiterResultCompleted;
}

- (void)attachScreenshotNamed:(NSString *)name {
    XCTAttachment *attachment = [XCTAttachment attachmentWithScreenshot:[[XCUIScreen mainScreen] screenshot]];
    attachment.name = name;
    attachment.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:attachment];
}

#pragma mark - Tests

- (void)testNotesCoverShowsFakeNotes {
    [self notesTitle];

    [self requireElement:self.app.staticTexts[@"Today"] timeout:10.0 description:@"The Today section header"];
    [self requireElement:self.app.staticTexts[@"Groceries"] timeout:10.0 description:@"The Groceries note"];
    [self requireElement:self.app.staticTexts[@"Homework"] timeout:10.0 description:@"The Homework note"];
    [self requireElement:self.app.staticTexts[@"Previous 7 Days"] timeout:10.0 description:@"The Previous 7 Days section header"];
    [self requireElement:self.app.staticTexts[@"Weekend"] timeout:10.0 description:@"The Weekend note"];

    XCUIElement *folders = [self requireElement:self.app.buttons[@"Folders"] timeout:10.0 description:@"The Folders button"];
    XCTAssertTrue(folders.enabled, @"The Folders button should look enabled, like in Notes.");

    XCUIElement *status = [self requireElement:self.app.staticTexts[@"unlock.status"] timeout:10.0 description:@"The unlock status badge"];
    XCTAssertEqualObjects(status.label, @"LOCKED", @"The cover should start locked.");

    [self attachScreenshotNamed:@"01-notes-cover"];
}

- (void)testTripleTapTitleUnlocks {
    XCUIElement *title = [self notesTitle];
    [self attachScreenshotNamed:@"02-notes-before-triple-tap"];

    BOOL unlocked = NO;
    for (NSInteger attempt = 0; attempt < 2 && !unlocked; attempt++) {
        [title tapWithNumberOfTaps:3 numberOfTouches:1];
        unlocked = [self waitForUnlockedWithTimeout:3.0];
    }
    XCTAssertTrue(unlocked, @"Triple-tapping the Notes title did not unlock the cover.\n%@", self.app.debugDescription);

    [self attachScreenshotNamed:@"03-unlocked-by-triple-tap"];
}

- (void)testCornerLongPressUnlocks {
    [self notesTitle];

    XCUIElement *navBar = self.app.navigationBars.firstMatch;
    [self requireElement:navBar timeout:10.0 description:@"The navigation bar"];
    [self attachScreenshotNamed:@"04-notes-before-corner-hold"];

    // 0.82 of the width is 60-70 pt from the right edge: inside the 90 pt
    // top-right hot zone, but left of the Compose button. 0.3 of the height is
    // in the title row whether or not the search field is inside the bar.
    XCUICoordinate *corner = [navBar coordinateWithNormalizedOffset:CGVectorMake(0.82, 0.3)];

    BOOL unlocked = NO;
    for (NSInteger attempt = 0; attempt < 2 && !unlocked; attempt++) {
        [corner pressForDuration:1.5];
        unlocked = [self waitForUnlockedWithTimeout:3.0];
    }
    XCTAssertTrue(unlocked, @"Holding the top-right corner of the navigation bar did not unlock the cover.\n%@", self.app.debugDescription);

    [self attachScreenshotNamed:@"05-unlocked-by-corner-hold"];
}

@end
