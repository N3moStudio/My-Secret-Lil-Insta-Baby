#import <UIKit/UIKit.h>

int main(int argc, char *argv[]) {
    NSString *appDelegateClassName;
    @autoreleasepool {
        appDelegateClassName = NSStringFromClass(NSClassFromString(@"AppDelegate"));
    }
    return UIApplicationMain(argc, argv, nil, appDelegateClassName);
}
