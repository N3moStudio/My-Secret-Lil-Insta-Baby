#import <UIKit/UIKit.h>

@interface FakeNotesViewController : UITableViewController
@property (nonatomic, copy) void (^onUnlock)(void);
@end
