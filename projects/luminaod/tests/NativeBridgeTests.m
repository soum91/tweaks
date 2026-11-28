// Runtime adapter tests with substitute native objects. These prove ownership,
// routing, policy preservation and rollback, not on-device AOD functionality.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <os/lock.h>
#import "NativeBridge.h"
#define CHECK(x) do { if(!(x)) { NSLog(@"FAIL line %d: %s",__LINE__,#x); exit(1); } } while(0)
static NSInteger ModeValue=0;
static NSUInteger NativeNotifications=0, Acquires=0, Invalidates=0;
@interface SBBacklightPlatformProvider : NSObject { @public os_unfair_lock _lock; BOOL _lock_alwaysOnEnabled; }
@property id windowScene;
- (BOOL)isAlwaysOnEnabled;
- (void)_updateAlwaysOnEnabled;
- (void)completeInitializationAfterBLSStartup;
@end
@implementation SBBacklightPlatformProvider
- (BOOL)isAlwaysOnEnabled { return _lock_alwaysOnEnabled; }
- (void)_updateAlwaysOnEnabled {}
- (void)completeInitializationAfterBLSStartup {}
@end
@interface BLSHBacklightOSInterfaceProvider : NSObject { @public os_unfair_lock _lock; BOOL _deviceSupportsAlwaysOn; BOOL _supportsFlipbookState; BOOL _lock_kernelSpecialMode; id _platformProvider; }
- (id)initWithPlatformProvider:(id)p;
- (BOOL)supportsFlipbookState;
@end
@implementation BLSHBacklightOSInterfaceProvider
- (id)initWithPlatformProvider:(id)p { if((self=[super init])) _platformProvider=p; return self; }
- (BOOL)supportsFlipbookState { return _supportsFlipbookState; }
@end
@interface BLSHAlwaysOnPresentationEngine : NSObject
- (void)startLiveUpdates;
- (void)startFlipbook;
- (NSInteger)engineState;
- (BOOL)isSuppressed;
- (void)renderFramesSession:(id)s didRenderFrame:(id)f timedOutEnvironments:(id)e;
- (void)renderFramesSession:(id)s failedToRenderSpecifier:(id)f error:(id)e timedOutEnvironments:(id)t;
@end
@implementation BLSHAlwaysOnPresentationEngine
- (void)startLiveUpdates {}
- (void)startFlipbook {}
- (NSInteger)engineState { return 7; }
- (BOOL)isSuppressed { return NO; }
- (void)renderFramesSession:(id)s didRenderFrame:(id)f timedOutEnvironments:(id)e {}
- (void)renderFramesSession:(id)s failedToRenderSpecifier:(id)f error:(id)e timedOutEnvironments:(id)t {}
@end
@interface BLSHBacklightTransitionStateMachine : NSObject { @public id _alwaysOnPresentationEngine; }
@property id platformProvider;
- (id)initWithPlatformProvider:(id)p osInterfaceProvider:(id)o inactiveBudgetPolicy:(id)b;
@end
@implementation BLSHBacklightTransitionStateMachine
- (id)initWithPlatformProvider:(id)p osInterfaceProvider:(id)o inactiveBudgetPolicy:(id)b { if((self=[super init])) {self.platformProvider=p;_alwaysOnPresentationEngine=[BLSHAlwaysOnPresentationEngine new];} return self; }
@end
@interface BLSHBacklightStateMachine : NSObject { @public
    os_unfair_lock _lock;
    // Padding deliberately differs from published iOS headers: no fixed offsets.
    uint64_t _padding[9];
    BOOL _deviceSupportsAlwaysOn, _lock_alwaysOnEnabledResolved, _lock_alwaysOnEnabledByPlatform;
    BOOL _lock_alwaysOnEnabledAfterInitialization, _lock_alwaysOnDisabledByAssertion, _lock_alwaysOnSuppressed;
    id _osInterfaceProvider;
}
@property id eventPerformer;
- (id)initWithPlatformProvider:(id)p eventPerformer:(id)e osInterfaceProvider:(id)o;
- (void)platformProvider:(id)p didChangeAlwaysOnSetting:(BOOL)b;
- (BOOL)isAlwaysOnEnabled;
- (BOOL)isAlwaysOnDisabledByAssertion;
- (NSString *)backlightStateDescription;
@end
@implementation BLSHBacklightStateMachine
- (id)initWithPlatformProvider:(id)p eventPerformer:(id)e osInterfaceProvider:(id)o { if((self=[super init])) {self.eventPerformer=e;_osInterfaceProvider=o;_lock_alwaysOnEnabledAfterInitialization=YES;for(int i=0;i<9;i++) _padding[i]=0x1234567812345678;} return self; }
- (void)platformProvider:(id)p didChangeAlwaysOnSetting:(BOOL)b { NativeNotifications++; _lock_alwaysOnEnabledByPlatform=b; _lock_alwaysOnEnabledResolved=_deviceSupportsAlwaysOn && b && _lock_alwaysOnEnabledAfterInitialization && !_lock_alwaysOnDisabledByAssertion && !_lock_alwaysOnSuppressed; }
- (BOOL)isAlwaysOnEnabled { return _lock_alwaysOnEnabledResolved; }
- (BOOL)isAlwaysOnDisabledByAssertion { return _lock_alwaysOnDisabledByAssertion; }
- (NSString *)backlightStateDescription { return @"mock state"; }
@end
static BLSHBacklightStateMachine *SharedMachine;
@interface BLSHBacklightHost : NSObject
+ (id)sharedBacklightHost;
@end
@implementation BLSHBacklightHost
+ (id)sharedBacklightHost { return SharedMachine; }
@end
@interface BLSDisableFlipbookAttribute : NSObject
+ (id)disableFlipbook;
@end
@implementation BLSDisableFlipbookAttribute
+ (id)disableFlipbook { return [self new]; }
@end
@interface BLSAssertion : NSObject
@property BOOL invalidated;
+ (id)acquireWithExplanation:(id)e observer:(id)o attributes:(id)a;
- (BOOL)isAcquired;
- (void)invalidate;
@end
@implementation BLSAssertion
+ (id)acquireWithExplanation:(id)e observer:(id)o attributes:(NSArray *)a { CHECK(a.count==1); CHECK([a.firstObject isKindOfClass:BLSDisableFlipbookAttribute.class]); Acquires++; return [self new]; }
- (BOOL)isAcquired { return !self.invalidated; }
- (void)invalidate { if(!self.invalidated) Invalidates++; self.invalidated=YES; }
@end
static void Replace(Class cls,SEL sel,IMP impl,IMP *original) { Method m=class_getInstanceMethod(cls,sel); CHECK(m); *original=method_getImplementation(m); class_replaceMethod(cls,sel,impl,method_getTypeEncoding(m)); }
static void VerifyPadding(BLSHBacklightStateMachine *m) { for(int i=0;i<9;i++) CHECK(m->_padding[i]==0x1234567812345678); }
int main(void) { @autoreleasepool {
    SBBacklightPlatformProvider *p=[SBBacklightPlatformProvider new];
    BLSHBacklightOSInterfaceProvider *o=[[BLSHBacklightOSInterfaceProvider alloc] initWithPlatformProvider:p];
    BLSHBacklightTransitionStateMachine *t=[[BLSHBacklightTransitionStateMachine alloc] initWithPlatformProvider:p osInterfaceProvider:o inactiveBudgetPolicy:nil];
    SharedMachine=[[BLSHBacklightStateMachine alloc] initWithPlatformProvider:p eventPerformer:t osInterfaceProvider:o];
    CHECK(!SharedMachine.isAlwaysOnEnabled); CHECK(!o->_deviceSupportsAlwaysOn);
    IMP nativeResolvedGetter=class_getMethodImplementation(BLSHBacklightStateMachine.class,@selector(isAlwaysOnEnabled));
    LANativeBridgeStart(Replace,^NSInteger{return ModeValue;},^(NSString *s){NSLog(@"%@",s);});
    LANativeBridgeTick(YES);
    CHECK(SharedMachine.isAlwaysOnEnabled); CHECK(o->_deviceSupportsAlwaysOn); CHECK(NativeNotifications>0); CHECK(Acquires==1);
    CHECK([LANativeBridgeSnapshot()[@"disableFlipbookAssertionAcquired"] boolValue]);
    CHECK(class_getMethodImplementation(BLSHBacklightStateMachine.class,@selector(isAlwaysOnEnabled))==nativeResolvedGetter);
    CHECK(![LANativeBridgeSnapshot()[@"hardwareFlipbookSupportedReported"] boolValue]);
    VerifyPadding(SharedMachine);
    // Actual policy suppression always wins; the bridge does not force success.
    SharedMachine->_lock_alwaysOnDisabledByAssertion=YES;
    SharedMachine->_lock_alwaysOnSuppressed=YES;
    LANativeBridgeTick(YES);
    CHECK(!SharedMachine.isAlwaysOnEnabled); CHECK(SharedMachine->_lock_alwaysOnDisabledByAssertion); CHECK(SharedMachine->_lock_alwaysOnSuppressed);
    CHECK(![LANativeBridgeSnapshot()[@"machineReportedEnabled"] boolValue]);
    SharedMachine->_lock_alwaysOnDisabledByAssertion=NO;
    SharedMachine->_lock_alwaysOnSuppressed=NO;
    // Do not thaw an uninitialized native system: leave this gate untouched.
    SharedMachine->_lock_alwaysOnEnabledAfterInitialization=NO;
    LANativeBridgeTick(YES); CHECK(!SharedMachine.isAlwaysOnEnabled); CHECK(!SharedMachine->_lock_alwaysOnEnabledAfterInitialization);
    SharedMachine->_lock_alwaysOnEnabledAfterInitialization=YES;
    LANativeBridgeTick(YES); CHECK(SharedMachine.isAlwaysOnEnabled);
    [(BLSHAlwaysOnPresentationEngine *)t->_alwaysOnPresentationEngine startLiveUpdates];
    CHECK([LANativeBridgeSnapshot()[@"counters"][@"nativeLiveStarts"] integerValue]==1);
    // Disable restores pre-injection capability bits and releases our assertion.
    ModeValue=-1; LANativeBridgeTick(YES);
    CHECK(!SharedMachine.isAlwaysOnEnabled); CHECK(!SharedMachine->_deviceSupportsAlwaysOn); CHECK(!o->_deviceSupportsAlwaysOn); CHECK(![p isAlwaysOnEnabled]); CHECK(Invalidates==1); VerifyPadding(SharedMachine);
    // A new native object after hook installation retains normal init ownership.
    BLSHBacklightOSInterfaceProvider *o2=[[BLSHBacklightOSInterfaceProvider alloc] initWithPlatformProvider:p];
    BLSHBacklightStateMachine *m2=[[BLSHBacklightStateMachine alloc] initWithPlatformProvider:p eventPerformer:t osInterfaceProvider:o2];
    SharedMachine=m2; ModeValue=2; LANativeBridgeTick(YES);
    CHECK(m2.isAlwaysOnEnabled); CHECK(o2->_deviceSupportsAlwaysOn); CHECK(![LANativeBridgeSnapshot()[@"disableFlipbookAssertionAcquired"] boolValue]);
    CHECK(Acquires==1); VerifyPadding(m2);
    ModeValue=-1; LANativeBridgeTick(YES); CHECK(!m2->_deviceSupportsAlwaysOn); CHECK(!o2->_deviceSupportsAlwaysOn);
    NSLog(@"PASS native bridge: late attach, new objects, original notifications, policy preservation, untouched startup gate, renderer observation, current ABI layout and rollback");
} return 0; }
