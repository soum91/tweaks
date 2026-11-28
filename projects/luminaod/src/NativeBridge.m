#import "NativeBridge.h"
#import <objc/message.h>
#import <os/lock.h>

static LANativeHook Hook;
static NSInteger (^Mode)(void);
static void (^Log)(NSString *);
static NSMutableSet *Hooks;
static NSMutableDictionary *Metrics;
static __weak id Platform, Machine, OSProvider, Transition, Engine, LiveScene;
static id FlipbookAssertion, SceneAssertion;
static BOOL Dirty=YES, Applying;
static NSInteger AppliedMode=NSIntegerMin;
static __weak id AppliedMachine, AppliedPlatform;
static char OriginalCapabilityKey;

static BOOL NativeRequested(void) { NSInteger m=Mode?Mode():-1; return m==0 || m==2; }
static void Note(NSString *s) { if(Log) Log(s); }
static id Object(id o,NSString *name) {
    SEL s=NSSelectorFromString(name); if(!o || ![o respondsToSelector:s]) return nil;
    NSMethodSignature *sig=[o methodSignatureForSelector:s];
    return sig.numberOfArguments==2 && sig.methodReturnType[0]=='@' ? ((id(*)(id,SEL))objc_msgSend)(o,s) : nil;
}
static BOOL Bool(id o,NSString *name) {
    SEL s=NSSelectorFromString(name); if(!o || ![o respondsToSelector:s]) return NO;
    NSMethodSignature *sig=[o methodSignatureForSelector:s];
    return sig.numberOfArguments==2 && (!strcmp(sig.methodReturnType,@encode(BOOL)) || !strcmp(sig.methodReturnType,"c")) && ((BOOL(*)(id,SEL))objc_msgSend)(o,s);
}
static id ObjectIvar(id o,const char *name) {
    if(!o) return nil;
    Ivar i=class_getInstanceVariable(object_getClass(o),name);
    if(!i || ivar_getTypeEncoding(i)[0]!='@') return nil;
    return object_getIvar(o,i);
}
static BOOL Is(id o,NSString *name) { Class c=NSClassFromString(name); return c && [o isKindOfClass:c]; }
static os_unfair_lock *InstanceLock(id o) {
    Ivar i=class_getInstanceVariable(object_getClass(o),"_lock");
    if(!i || strncmp(ivar_getTypeEncoding(i),"{os_unfair_lock_s",strlen("{os_unfair_lock_s"))) return NULL;
    ptrdiff_t n=ivar_getOffset(i); if(n<0 || n+sizeof(os_unfair_lock)>class_getInstanceSize(object_getClass(o))) return NULL;
    return (os_unfair_lock *)((uint8_t *)(__bridge void *)o+n);
}
static BOOL *BoolSlot(id o,const char *name) {
    if(!o) return NULL;
    Ivar i=class_getInstanceVariable(object_getClass(o),name);
    if(!i || (strcmp(ivar_getTypeEncoding(i),@encode(BOOL)) && strcmp(ivar_getTypeEncoding(i),"c"))) return NULL;
    ptrdiff_t n=ivar_getOffset(i); if(n<0 || n+sizeof(BOOL)>class_getInstanceSize(object_getClass(o))) return NULL;
    return (BOOL *)((uint8_t *)(__bridge void *)o+n);
}
static NSDictionary *Flags(id o,NSArray<NSString *> *names) {
    NSMutableDictionary *result=[NSMutableDictionary dictionary]; if(!o) return result;
    os_unfair_lock *lock=InstanceLock(o); if(lock) os_unfair_lock_lock(lock);
    for(NSString *name in names) { BOOL *slot=BoolSlot(o,name.UTF8String); if(slot) result[name]=@(*slot); }
    if(lock) os_unfair_lock_unlock(lock);
    return result;
}
static BOOL Capability(id o,BOOL enable) {
    // Only the static hardware-eligibility cache is repaired. Never alter the
    // resolved state, suppression, startup-complete flag, or policy assertions.
    if(!o || (!Is(o,@"BLSHBacklightStateMachine") && !Is(o,@"BLSHBacklightOSInterfaceProvider"))) return NO;
    BOOL *slot=BoolSlot(o,"_deviceSupportsAlwaysOn"); os_unfair_lock *lock=InstanceLock(o);
    if(!slot || !lock) return NO; // Unknown runtime layout fails closed.
    NSNumber *baseline=objc_getAssociatedObject(o,&OriginalCapabilityKey);
    os_unfair_lock_lock(lock); BOOL old=*slot;
    if(enable) *slot=YES; else if(baseline) *slot=baseline.boolValue;
    os_unfair_lock_unlock(lock);
    if(enable && !baseline) objc_setAssociatedObject(o,&OriginalCapabilityKey,@(old),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if(!enable) objc_setAssociatedObject(o,&OriginalCapabilityKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return YES;
}
static void Count(NSString *name) { @synchronized(Metrics) { Metrics[name]=@([Metrics[name] unsignedIntegerValue]+1); } }
static void CapturePlatform(id o) { if(Is(o,@"SBBacklightPlatformProvider")) { if(Platform!=o) Dirty=YES; Platform=o; } }
static void CaptureOS(id o) { if(Is(o,@"BLSHBacklightOSInterfaceProvider")) { OSProvider=o; CapturePlatform(ObjectIvar(o,"_platformProvider")); } }
static void CaptureMachine(id o) {
    if(!Is(o,@"BLSHBacklightStateMachine")) return;
    if(Machine!=o) Dirty=YES; Machine=o;
    CaptureOS(ObjectIvar(o,"_osInterfaceProvider"));
    id t=Object(o,@"eventPerformer");
    if(Is(t,@"BLSHBacklightTransitionStateMachine")) { Transition=t; CapturePlatform(Object(t,@"platformProvider")); id e=ObjectIvar(t,"_alwaysOnPresentationEngine"); if(e) Engine=e; }
}
static void Discover(void) {
    CaptureMachine(Object(NSClassFromString(@"BLSHBacklightHost"),@"sharedBacklightHost"));
    id b=Object(NSClassFromString(@"BLSBacklight"),@"sharedBacklight");
    CaptureMachine(ObjectIvar(b,"_backlightProxy"));
    if(Transition) { CapturePlatform(Object(Transition,@"platformProvider")); id e=ObjectIvar(Transition,"_alwaysOnPresentationEngine"); if(e) Engine=e; }
}
static BOOL (*OriginalPlatformEnabled)(id,SEL);
static BOOL PlatformEnabled(id o,SEL s) { CapturePlatform(o); return NativeRequested() ? YES : OriginalPlatformEnabled(o,s); }
static void (*OriginalUpdate)(id,SEL);
static void Update(id o,SEL s) { OriginalUpdate(o,s); CapturePlatform(o); Dirty=YES; }
static void (*OriginalPlatformChanged)(id,SEL,id,BOOL);
static void PlatformChanged(id o,SEL s,id platform,BOOL enabled) {
    CaptureMachine(o); CapturePlatform(platform); BOOL requested=NativeRequested();
    Capability(o,requested);
    // Use Apple's real change handler. Its original resolved-state getter and
    // all assertion/suppression inputs remain authoritative and untouched.
    OriginalPlatformChanged(o,s,platform,requested?YES:enabled);
    Count(@"platformNotificationsDelivered");
}
typedef id (*LAInitOne)(id,SEL,id) __attribute__((ns_returns_retained));
typedef id (*LAInitThree)(id,SEL,id,id,id) __attribute__((ns_returns_retained));
static LAInitOne OriginalOSInit;
static id OSInit(id o,SEL s,id platform) __attribute__((ns_returns_retained));
static id OSInit(id o,SEL s,id platform) { id r=OriginalOSInit(o,s,platform); CaptureOS(r); Capability(r,NativeRequested()); return r; }
static LAInitThree OriginalMachineInit;
static id MachineInit(id o,SEL s,id platform,id performer,id os) __attribute__((ns_returns_retained));
static id MachineInit(id o,SEL s,id platform,id performer,id os) { id r=OriginalMachineInit(o,s,platform,performer,os); CaptureMachine(r); CapturePlatform(platform); CaptureOS(os); Capability(r,NativeRequested()); return r; }
static LAInitThree OriginalTransitionInit;
static id TransitionInit(id o,SEL s,id platform,id os,id policy) __attribute__((ns_returns_retained));
static id TransitionInit(id o,SEL s,id platform,id os,id policy) { id r=OriginalTransitionInit(o,s,platform,os,policy); Transition=r; CapturePlatform(platform); CaptureOS(os); Engine=ObjectIvar(r,"_alwaysOnPresentationEngine"); Dirty=YES; return r; }
static void (*OriginalPlatformComplete)(id,SEL);
static void PlatformComplete(id o,SEL s) { OriginalPlatformComplete(o,s); CapturePlatform(o); Dirty=YES; }
static void (*OriginalFlipbookStart)(id,SEL);
static void FlipbookStart(id o,SEL s) { Engine=o; Count(@"flipbookStarts"); Note(@"Apple AOD engine entered startFlipbook"); OriginalFlipbookStart(o,s); }
static void (*OriginalLiveStart)(id,SEL);
static void LiveStart(id o,SEL s) { Engine=o; Count(@"nativeLiveStarts"); Note(@"Apple AOD engine entered startLiveUpdates"); OriginalLiveStart(o,s); }
static void (*OriginalFrame)(id,SEL,id,id,id);
static void Frame(id o,SEL s,id session,id frame,id timedout) { Engine=o; Count(@"renderedFrames"); OriginalFrame(o,s,session,frame,timedout); }
static void (*OriginalFrameError)(id,SEL,id,id,id,id);
static void FrameError(id o,SEL s,id session,id spec,id error,id timedout) { Count(@"renderFailures"); Note([NSString stringWithFormat:@"Apple AOD frame rendering failed: %@",error?:@"no error detail"]); OriginalFrameError(o,s,session,spec,error,timedout); }
static void (*OriginalBacklightState)(id,SEL,id,NSInteger,NSInteger);
static void BacklightState(id o,SEL s,id controller,NSInteger state,NSInteger source) { Count(@"backlightTransitions"); Note([NSString stringWithFormat:@"Native backlight transition state=%ld source=%ld",(long)state,(long)source]); OriginalBacklightState(o,s,controller,state,source); }

static BOOL Install(NSString *name,NSString *selector,IMP replacement,IMP *original,const char *ret,NSArray<NSString *> *arguments) {
    if(!Hook) return NO;
    NSString *key=[name stringByAppendingFormat:@" %@",selector]; if([Hooks containsObject:key]) return YES;
    Class cls=NSClassFromString(name); Method m=cls?class_getInstanceMethod(cls,NSSelectorFromString(selector)):NULL;
    if(!m) return NO;
    NSMethodSignature *sig=[NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(m)];
    BOOL ok=!strcmp(sig.methodReturnType,ret) && sig.numberOfArguments==arguments.count+2;
    if(ok) for(NSUInteger i=0;i<arguments.count;i++) if(strcmp([sig getArgumentTypeAtIndex:i+2],arguments[i].UTF8String)) { ok=NO; break; }
    if(!ok) { [Hooks addObject:key]; Note([@"Native bridge ABI mismatch; skipped " stringByAppendingString:key]); return NO; }
    Hook(cls,NSSelectorFromString(selector),replacement,original); [Hooks addObject:key]; return YES;
}
static void InstallAll(void) {
    Install(@"SBBacklightPlatformProvider",@"isAlwaysOnEnabled",(IMP)PlatformEnabled,(IMP *)&OriginalPlatformEnabled,@encode(BOOL),@[]);
    Install(@"SBBacklightPlatformProvider",@"_updateAlwaysOnEnabled",(IMP)Update,(IMP *)&OriginalUpdate,@encode(void),@[]);
    Install(@"SBBacklightPlatformProvider",@"completeInitializationAfterBLSStartup",(IMP)PlatformComplete,(IMP *)&OriginalPlatformComplete,@encode(void),@[]);
    Install(@"BLSHBacklightOSInterfaceProvider",@"initWithPlatformProvider:",(IMP)OSInit,(IMP *)&OriginalOSInit,@encode(id),@[@"@"]);
    Install(@"BLSHBacklightStateMachine",@"initWithPlatformProvider:eventPerformer:osInterfaceProvider:",(IMP)MachineInit,(IMP *)&OriginalMachineInit,@encode(id),@[@"@",@"@",@"@"]);
    Install(@"BLSHBacklightStateMachine",@"platformProvider:didChangeAlwaysOnSetting:",(IMP)PlatformChanged,(IMP *)&OriginalPlatformChanged,@encode(void),@[@"@",@(@encode(BOOL))]);
    Install(@"BLSHBacklightTransitionStateMachine",@"initWithPlatformProvider:osInterfaceProvider:inactiveBudgetPolicy:",(IMP)TransitionInit,(IMP *)&OriginalTransitionInit,@encode(id),@[@"@",@"@",@"@"]);
    Install(@"BLSHAlwaysOnPresentationEngine",@"startFlipbook",(IMP)FlipbookStart,(IMP *)&OriginalFlipbookStart,@encode(void),@[]);
    Install(@"BLSHAlwaysOnPresentationEngine",@"startLiveUpdates",(IMP)LiveStart,(IMP *)&OriginalLiveStart,@encode(void),@[]);
    Install(@"BLSHAlwaysOnPresentationEngine",@"renderFramesSession:didRenderFrame:timedOutEnvironments:",(IMP)Frame,(IMP *)&OriginalFrame,@encode(void),@[@"@",@"@",@"@"]);
    Install(@"BLSHAlwaysOnPresentationEngine",@"renderFramesSession:failedToRenderSpecifier:error:timedOutEnvironments:",(IMP)FrameError,(IMP *)&OriginalFrameError,@encode(void),@[@"@",@"@",@"@",@"@"]);
    Install(@"SBLockScreenManager",@"backlightController:didTransitionToBacklightState:source:",(IMP)BacklightState,(IMP *)&OriginalBacklightState,@encode(void),@[@"@",@(@encode(NSInteger)),@(@encode(NSInteger))]);
}
static void Invalidate(id o) { SEL s=NSSelectorFromString(@"invalidate"); if([o respondsToSelector:s]) ((void(*)(id,SEL))objc_msgSend)(o,s); }
static void UpdateAssertions(BOOL changed) {
    BOOL software=Mode && Mode()==0;
    if(!software) { if(FlipbookAssertion) { Invalidate(FlipbookAssertion); FlipbookAssertion=nil; Note(@"Released native disable-flipbook assertion"); } if(SceneAssertion) { Invalidate(SceneAssertion); SceneAssertion=nil; LiveScene=nil; } return; }
    if(changed && FlipbookAssertion && !Bool(FlipbookAssertion,@"isAcquired")) { Invalidate(FlipbookAssertion); FlipbookAssertion=nil; }
    if(!FlipbookAssertion) {
        id attribute=Object(NSClassFromString(@"BLSDisableFlipbookAttribute"),@"disableFlipbook");
        Class c=NSClassFromString(@"BLSAssertion"); SEL s=NSSelectorFromString(@"acquireWithExplanation:observer:attributes:");
        NSMethodSignature *sig=[c methodSignatureForSelector:s];
        if(attribute && sig.numberOfArguments==5 && sig.methodReturnType[0]=='@') {
            FlipbookAssertion=((id(*)(id,SEL,id,id,id))objc_msgSend)(c,s,@"LuminAOD native live-rendering compatibility",nil,@[attribute]);
            Note(@"Requested Apple's disableFlipbook assertion (native live rendering, not dim-lock fallback)");
        }
    }
    BOOL locked=Bool(Object(NSClassFromString(@"SBLockScreenManager"),@"sharedInstance"),@"isUILocked");
    BOOL useScene=locked && Bool(Machine,@"isAlwaysOnEnabled") && !Bool(Machine,@"isAlwaysOnDisabledByAssertion");
    id scene=useScene?Object(Platform,@"windowScene"):nil;
    if(SceneAssertion && (!useScene || scene!=LiveScene)) { Invalidate(SceneAssertion); SceneAssertion=nil; LiveScene=nil; }
    if(scene && !SceneAssertion) {
        id manager=Object(NSClassFromString(@"SBFAlwaysOnLiveRenderingAssertionManager"),@"sharedInstance"); SEL s=NSSelectorFromString(@"acquireLiveRenderingAssertionForUIScene:reason:");
        NSMethodSignature *sig=[manager methodSignatureForSelector:s];
        if(sig.numberOfArguments==4 && sig.methodReturnType[0]=='@') { SceneAssertion=((id(*)(id,SEL,id,id))objc_msgSend)(manager,s,scene,@"LuminAOD native lock-screen rendering"); LiveScene=scene; }
    }
}
void LANativeBridgeStart(LANativeHook hook,NSInteger (^mode)(void),void (^log)(NSString *)) {
    Hook=hook; Mode=[mode copy]; Log=[log copy]; Hooks=[NSMutableSet set]; Metrics=[NSMutableDictionary dictionary];
    InstallAll(); Note(@"Native bridge installed; resolved AOD state remains Apple's original getter");
}
void LANativeBridgeTick(BOOL changed) {
    if(!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ LANativeBridgeTick(changed); }); return; }
    InstallAll(); Discover();
    if(Applying) return;
    NSInteger mode=Mode?Mode():-1;
    BOOL refresh=changed || Dirty || AppliedMode!=mode || AppliedMachine!=Machine || AppliedPlatform!=Platform;
    if(refresh) {
        Applying=YES; Dirty=NO; BOOL native=NativeRequested();
        BOOL stateReady=Capability(Machine,native),osReady=Capability(OSProvider,native);
        if(Platform && OriginalUpdate) OriginalUpdate(Platform,NSSelectorFromString(@"_updateAlwaysOnEnabled"));
        if(Machine && Platform && OriginalPlatformChanged && OriginalPlatformEnabled) {
            BOOL requested=native?YES:OriginalPlatformEnabled(Platform,NSSelectorFromString(@"isAlwaysOnEnabled"));
            OriginalPlatformChanged(Machine,NSSelectorFromString(@"platformProvider:didChangeAlwaysOnSetting:"),Platform,requested);
            Count(@"platformNotificationsDelivered");
            Note([NSString stringWithFormat:@"Native bridge applied: requested=%d stateCacheReady=%d osCacheReady=%d actualResolved=%d assertionDisabled=%d",requested,stateReady,osReady,Bool(Machine,@"isAlwaysOnEnabled"),Bool(Machine,@"isAlwaysOnDisabledByAssertion")]);
        } else Note(@"Native bridge waiting for original backlight platform/state machine");
        AppliedMode=mode; AppliedMachine=Machine; AppliedPlatform=Platform; Applying=NO;
    }
    UpdateAssertions(changed || refresh);
}
NSDictionary *LANativeBridgeSnapshot(void) {
    NSMutableDictionary *s=[NSMutableDictionary dictionary];
    s[@"requestedNative"]=@(NativeRequested()); s[@"platformFound"]=@(Platform!=nil); s[@"stateMachineFound"]=@(Machine!=nil); s[@"osProviderFound"]=@(OSProvider!=nil); s[@"transitionFound"]=@(Transition!=nil); s[@"engineFound"]=@(Engine!=nil);
    s[@"platformOriginalEnabled"]=@(Platform && OriginalPlatformEnabled && OriginalPlatformEnabled(Platform,NSSelectorFromString(@"isAlwaysOnEnabled")));
    s[@"machineReportedEnabled"]=@(Bool(Machine,@"isAlwaysOnEnabled")); s[@"disabledByNativeAssertion"]=@(Bool(Machine,@"isAlwaysOnDisabledByAssertion"));
    s[@"platformCachedFlags"]=Flags(Platform,@[@"_lock_alwaysOnEnabled"]);
    s[@"machineFlags"]=Flags(Machine,@[@"_deviceSupportsAlwaysOn",@"_lock_alwaysOnEnabledResolved",@"_lock_alwaysOnEnabledByPlatform",@"_lock_alwaysOnEnabledAfterInitialization",@"_lock_alwaysOnDisabledByAssertion",@"_lock_alwaysOnSuppressed"]);
    s[@"osFlags"]=Flags(OSProvider,@[@"_deviceSupportsAlwaysOn",@"_supportsFlipbookState",@"_lock_kernelSpecialMode"]);
    s[@"hardwareFlipbookSupportedReported"]=@(Bool(OSProvider,@"supportsFlipbookState")); s[@"nativeLiveRenderingRequested"]=@(Mode && Mode()==0); s[@"disableFlipbookAssertionAcquired"]=@(Bool(FlipbookAssertion,@"isAcquired")); s[@"nativeSceneLiveAssertionValid"]=@(Bool(SceneAssertion,@"valid"));
    s[@"nativeEngineState"]=@"unavailable";
    if(Engine && [Engine respondsToSelector:NSSelectorFromString(@"engineState")]) s[@"nativeEngineState"]=@(((NSInteger(*)(id,SEL))objc_msgSend)(Engine,NSSelectorFromString(@"engineState")));
    id stateText=Object(Machine,@"backlightStateDescription"); if([stateText isKindOfClass:NSString.class]) s[@"backlightDescription"]=stateText;
    s[@"engineSuppressed"]=@(Bool(Engine,@"isSuppressed")); s[@"hardwareAODVerified"]=@NO;
    @synchronized(Metrics) { s[@"counters"]=[Metrics copy]?:@{}; }
    s[@"hooks"]=Hooks.allObjects?:@[];
    return s;
}
