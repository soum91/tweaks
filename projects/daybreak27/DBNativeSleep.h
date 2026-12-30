#import <Foundation/Foundation.h>

// Runs only inside the Apple Health application. All results contain fixed,
// non-personal codes for the SpringBoard status bridge.
void DBNativeSleepCheck(void);
void DBNativeSleepApplyIfRequested(void);

// iOS 27 host entry points. Observe on main. Status delivery is on main.
// The callback reports native_readback_match only after fetching saved data.
void DB27Observe(void (^handler)(NSString *));
BOOL DB27Submit(NSDate *wake);
