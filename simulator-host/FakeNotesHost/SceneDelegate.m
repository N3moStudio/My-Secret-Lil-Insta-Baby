#import <UIKit/UIKit.h>
#import "FakeNotesViewController.h"

// Test host for FakeNotesViewController. It wraps the fake Notes screen in a
// UINavigationController and adds a small status badge that turns from LOCKED
// into UNLOCKED when the secret gesture fires, so XCUITest can detect the
// unlock. This host app is only for the Simulator tests; it is not part of the
// injected tweak.
@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) return;

    UIWindowScene *windowScene = (UIWindowScene *)scene;
    UIWindow *window = [[UIWindow alloc] initWithWindowScene:windowScene];
    window.backgroundColor = UIColor.systemBackgroundColor;

    FakeNotesViewController *notes = [[FakeNotesViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:notes];
    window.rootViewController = nav;
    self.window = window;

    UILabel *status = [[UILabel alloc] initWithFrame:CGRectZero];
    status.translatesAutoresizingMaskIntoConstraints = NO;
    status.text = @"LOCKED";
    status.textAlignment = NSTextAlignmentCenter;
    status.font = [UIFont monospacedSystemFontOfSize:15.0 weight:UIFontWeightBold];
    status.textColor = UIColor.whiteColor;
    status.backgroundColor = [UIColor colorWithRed:0.80 green:0.10 blue:0.10 alpha:0.92];
    status.layer.cornerRadius = 10.0;
    status.clipsToBounds = YES;
    status.userInteractionEnabled = NO;
    status.isAccessibilityElement = YES;
    status.accessibilityIdentifier = @"unlock.status";

    [window addSubview:status];
    [NSLayoutConstraint activateConstraints:@[
        [status.centerXAnchor constraintEqualToAnchor:window.centerXAnchor],
        [status.bottomAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.bottomAnchor constant:-12.0],
        [status.widthAnchor constraintEqualToConstant:170.0],
        [status.heightAnchor constraintEqualToConstant:36.0]
    ]];

    __weak UILabel *weakStatus = status;
    notes.onUnlock = ^{
        weakStatus.text = @"UNLOCKED";
        weakStatus.backgroundColor = [UIColor colorWithRed:0.10 green:0.55 blue:0.20 alpha:0.95];
    };

    [window makeKeyAndVisible];
}

@end
