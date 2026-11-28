#import <Foundation/Foundation.h>
#import <objc/runtime.h>
typedef void (*LANativeHook)(Class,SEL,IMP,IMP *);
// Mode -1 = disabled, 0 = native with live rendering, 1 = legacy dim screen,
// 2 = native hardware pipeline. No native success getter is overridden.
void LANativeBridgeStart(LANativeHook hook, NSInteger (^mode)(void), void (^log)(NSString *));
void LANativeBridgeTick(BOOL configurationChanged);
NSDictionary *LANativeBridgeSnapshot(void);
