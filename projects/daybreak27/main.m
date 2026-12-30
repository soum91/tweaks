#import <UIKit/UIKit.h>
#import <EventKit/EventKit.h>
#import <BackgroundTasks/BackgroundTasks.h>
#import <math.h>
#import "DBNativeSleep.h"
#import "DBPlanner.h"

static NSString *const DB27RefreshIdentifier = @"com.soum91.daybreak.native27.refresh";
static void DB27ScheduleRefresh(void) {
    NSCalendar *calendar = NSCalendar.currentCalendar;
    NSDate *now = NSDate.date;
    NSInteger hour = [calendar component:NSCalendarUnitHour fromDate:now];
    NSDate *next;
    if (hour < 12) next = [calendar dateBySettingHour:12 minute:0 second:0 ofDate:now options:0];
    else if (hour >= 23) {
        NSDate *tomorrow = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:now options:0];
        next = [calendar dateBySettingHour:12 minute:0 second:0 ofDate:tomorrow options:0];
    } else next = [now dateByAddingTimeInterval:3600];
    BGAppRefreshTaskRequest *request = [[BGAppRefreshTaskRequest alloc] initWithIdentifier:DB27RefreshIdentifier];
    request.earliestBeginDate = next;
    [BGTaskScheduler.sharedScheduler cancelTaskRequestWithIdentifier:DB27RefreshIdentifier];
    NSError *error = nil;
    if (![BGTaskScheduler.sharedScheduler submitTaskRequest:request error:&error]) {
        [NSUserDefaults.standardUserDefaults setObject:
            [NSString stringWithFormat:@"Background scheduling %@ %ld", error.domain, (long)error.code]
            forKey:@"lastBackgroundError"];
    } else [NSUserDefaults.standardUserDefaults removeObjectForKey:@"lastBackgroundError"];
}

@interface DB27ViewController : UIViewController <UIDocumentPickerDelegate>
@property EKEventStore *events;
@property UITextView *report;
@property UITextField *lead;
@property UITextField *fallback;
@property NSDate *wake;
@property NSDate *plannedAt;
@property UIButton *applyButton;
@property BOOL requestOutstanding;
@property BOOL calculating;
@property (nonatomic, strong) UISwitch *automaticSwitch;
@property (nonatomic, strong) NSTimer *automaticTimer;
@property (nonatomic, strong) NSDate *pendingWake;
@property (nonatomic, copy) void (^backgroundCompletion)(BOOL);
- (void)runBackgroundWithCompletion:(void (^)(BOOL))completion;
- (void)expireBackground;
- (void)automaticTick;
@end
@interface DB27ViewController ()

@property NSMutableArray<UIButton *> *actionButtons;
@end

@implementation DB27ViewController
- (void)append:(NSString *)text {
    NSAssert(NSThread.isMainThread, @"UI must run on main");
    NSString *line = [NSString stringWithFormat:@"\n%@ · %@", [NSDateFormatter localizedStringFromDate:NSDate.date dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle], text];
    NSString *history = [NSUserDefaults.standardUserDefaults stringForKey:@"automaticHistory"] ?: @"";
    history = [history stringByAppendingString:line];
    if (history.length > 10000) history = [history substringFromIndex:history.length - 10000];
    [NSUserDefaults.standardUserDefaults setObject:history forKey:@"automaticHistory"];
    self.report.text = [self.report.text stringByAppendingString:line];
}
- (UIButton *)button:(NSString *)title action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    UIButtonConfiguration *configuration = [UIButtonConfiguration borderedButtonConfiguration];
    configuration.title = title;
    configuration.baseForegroundColor = UIColor.labelColor;
    configuration.contentInsets = NSDirectionalEdgeInsetsMake(12, 14, 12, 14);
    button.configuration = configuration;
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:48].active = YES;
    [button setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.actionButtons addObject:button];
    button.accessibilityIdentifier = title;
    return button;
}
- (UITextField *)field:(NSString *)placeholder value:(NSString *)value {
    UITextField *field = [UITextField new];
    field.placeholder = placeholder;
    field.text = value;
    field.borderStyle = UITextBorderStyleRoundedRect;
    [field.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    return field;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Daybreak";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"automaticEnabled": @YES}];
    self.events = [EKEventStore new];
    self.actionButtons = [NSMutableArray array];
    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 10;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:18],
        [stack.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-18],
        [stack.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12],
        [stack.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-12]
    ]];
    NSDictionary *info = NSBundle.mainBundle.infoDictionary;
    UILabel *version = [UILabel new];
    version.text = [NSString stringWithFormat:@"Installed %@ (%@)",
                    info[@"CFBundleShortVersionString"], info[@"CFBundleVersion"]];
    [stack addArrangedSubview:version];
    UILabel *automaticLabel = [UILabel new];
    automaticLabel.text = @"Automatic wake updates";
    self.automaticSwitch = [UISwitch new];
    self.automaticSwitch.on = [NSUserDefaults.standardUserDefaults boolForKey:@"automaticEnabled"];
    [self.automaticSwitch addTarget:self action:@selector(automaticChanged) forControlEvents:UIControlEventValueChanged];
    UIStackView *automaticRow = [[UIStackView alloc] initWithArrangedSubviews:@[automaticLabel, self.automaticSwitch]];
    [stack addArrangedSubview:automaticRow];
    UILabel *settings = [UILabel new];
    settings.text = @"Preparation minutes and fallback wake time (24h)";
    settings.numberOfLines = 0;
    [stack addArrangedSubview:settings];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    self.lead = [self field:@"Preparation minutes" value:[defaults stringForKey:@"lead"] ?: @"60"];
    self.fallback = [self field:@"Fallback HH:mm" value:[defaults stringForKey:@"fallback"] ?: @"08:30"];
    [stack addArrangedSubview:self.lead];
    [stack addArrangedSubview:self.fallback];
    [self.lead addTarget:self action:@selector(settingsEdited) forControlEvents:UIControlEventEditingChanged];
    [self.fallback addTarget:self action:@selector(settingsEdited) forControlEvents:UIControlEventEditingChanged];
    [self.lead addTarget:self action:@selector(settingsChanged) forControlEvents:UIControlEventEditingDidEnd];
    [self.fallback addTarget:self action:@selector(settingsChanged) forControlEvents:UIControlEventEditingDidEnd];
    [stack addArrangedSubview:[self button:@"Read Calendar and preview tomorrow" action:@selector(preview)]];
    self.applyButton = [self button:@"Apply native next wake-up" action:@selector(confirmApply)];
    self.applyButton.enabled = NO;
    [stack addArrangedSubview:self.applyButton];
    self.report = [UITextView new];
    self.report.editable = NO;
    self.report.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    self.report.text = [NSString stringWithFormat:
        @"Daybreak %@ (%@)\niOS %@ · %@\nAutomatic updates run after noon on app activation, Calendar changes and available background refresh. iOS chooses background timing. Native Sleep access requires device verification.",
        info[@"CFBundleShortVersionString"], info[@"CFBundleVersion"],
        UIDevice.currentDevice.systemVersion, UIDevice.currentDevice.model];
    self.report.text = [self.report.text stringByAppendingString:
        [defaults stringForKey:@"automaticHistory"] ?: @""];
    [stack addArrangedSubview:self.report];
    [self.report.heightAnchor constraintGreaterThanOrEqualToConstant:120].active = YES;
    self.report.accessibilityIdentifier = @"daybreak.report";
    UIStackView *exports = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self button:@"Copy" action:@selector(copyReport)],
        [self button:@"Share" action:@selector(shareReport)],
        [self button:@"Save" action:@selector(saveReport)]
    ]];
    exports.distribution = UIStackViewDistributionFillEqually;
    [stack addArrangedSubview:exports];
    __weak typeof(self) weakSelf = self;
    DB27Observe(^(NSString *code) {
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf) return;
        [strongSelf append:code];
        if ([code isEqual:@"native_write_submitted"]) return;
        if ([code isEqual:@"native_request_consumed"]) return;
        BOOL verified = [code isEqual:@"native_readback_match"] || [code isEqual:@"native_already_matched"];
        if (verified && strongSelf.pendingWake) {
            [NSUserDefaults.standardUserDefaults setObject:strongSelf.pendingWake forKey:@"lastVerifiedWake"];
        }
        strongSelf.pendingWake = nil;
        [strongSelf finishBackground:verified];
        strongSelf.requestOutstanding = NO;
        strongSelf.applyButton.enabled = strongSelf.wake != nil;
    });
    if (![NSProcessInfo.processInfo.arguments containsObject:@"--verify-ui"]) {
        self.automaticTimer = [NSTimer scheduledTimerWithTimeInterval:60 target:self selector:@selector(automaticTick) userInfo:nil repeats:YES];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(automaticTick) name:EKEventStoreChangedNotification object:nil];
        if (self.automaticSwitch.on) {
            DB27ScheduleRefresh();
            NSString *error = [defaults stringForKey:@"lastBackgroundError"];
            if (error) [self append:error];
        }
    }
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (![NSProcessInfo.processInfo.arguments containsObject:@"--verify-ui"]) {
        [self automaticTick];
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [self.view layoutIfNeeded];
        NSMutableArray *results = [NSMutableArray array];
        for (UIButton *button in self.actionButtons) {
            CGRect frame = [button convertRect:button.bounds toView:self.view];
            [results addObject:@{
                @"title": button.configuration.title ?: @"",
                @"renderedTitle": button.titleLabel.text ?: @"",
                @"height": @(frame.size.height),
                @"insideScreen": @(CGRectContainsRect(self.view.bounds, frame))
            }];
        }
        NSData *data = [NSJSONSerialization dataWithJSONObject:results options:0 error:nil];
        NSURL *documents = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
        [data writeToURL:[documents URLByAppendingPathComponent:@"ui-verification.json"] atomically:YES];
    });
}
- (BOOL)settingsHour:(NSInteger *)hour minute:(NSInteger *)minute lead:(NSInteger *)lead {
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"^([01][0-9]|2[0-3]):[0-5][0-9]$" options:0 error:nil];
    NSString *fallback = self.fallback.text;
    NSCharacterSet *nonDigits = NSCharacterSet.decimalDigitCharacterSet.invertedSet;
    if (!fallback || [regex numberOfMatchesInString:fallback options:0 range:NSMakeRange(0, fallback.length)] != 1 ||
        !self.lead.text.length || [self.lead.text rangeOfCharacterFromSet:nonDigits].location != NSNotFound ||
        self.lead.text.integerValue > 720) {
        [self append:@"Enter preparation minutes 0–720 and a fallback such as 08:30."];
        return NO;
    }
    NSArray *parts = [fallback componentsSeparatedByString:@":"];
    *hour = [parts[0] integerValue];
    *minute = [parts[1] integerValue];
    *lead = self.lead.text.integerValue;
    [NSUserDefaults.standardUserDefaults setObject:self.lead.text forKey:@"lead"];
    [NSUserDefaults.standardUserDefaults setObject:fallback forKey:@"fallback"];
    return YES;
}
- (void)finishBackground:(BOOL)success {
    void (^completion)(BOOL) = self.backgroundCompletion;
    self.backgroundCompletion = nil;
    if (completion) completion(success);
}
- (void)automaticChanged {
    [NSUserDefaults.standardUserDefaults setBool:self.automaticSwitch.on forKey:@"automaticEnabled"];
    if (self.automaticSwitch.on) {
        [self previewAutomatically:YES];
        DB27ScheduleRefresh();
    } else {
        [BGTaskScheduler.sharedScheduler cancelTaskRequestWithIdentifier:DB27RefreshIdentifier];
        [self append:@"Automatic updates off."];
        [self finishBackground:NO];
    }
}
- (void)settingsEdited {
    self.wake = nil;
    self.plannedAt = nil;
    self.applyButton.enabled = NO;
}
- (void)settingsChanged {
    NSInteger hour, minute, lead;
    if ([self settingsHour:&hour minute:&minute lead:&lead] && self.automaticSwitch.on) {
        [self previewAutomatically:YES];
    }
}
- (void)automaticTick {
    if ([NSProcessInfo.processInfo.arguments containsObject:@"--verify-ui"]) return;
    if (self.automaticSwitch.on && !self.requestOutstanding && !self.calculating) [self previewAutomatically:YES];
}
- (void)runBackgroundWithCompletion:(void (^)(BOOL))completion {
    if (self.backgroundCompletion || self.requestOutstanding || self.calculating) {
        completion(NO);
        return;
    }
    self.backgroundCompletion = completion;
    [self previewAutomatically:YES];
}
- (void)expireBackground {
    [self append:@"Background time expired. A submitted native write still requires its result."];
    [self finishBackground:NO];
}
- (void)preview {
    [self.view endEditing:YES];
    [self previewAutomatically:NO];
}
- (void)previewAutomatically:(BOOL)automatic {
    if (self.requestOutstanding || self.calculating) return;
    BOOL active = UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    if (automatic && (self.lead.isFirstResponder || self.fallback.isFirstResponder)) {
        [self finishBackground:NO];
        return;
    }
    if (automatic && (!self.automaticSwitch.on || [NSCalendar.currentCalendar component:NSCalendarUnitHour fromDate:NSDate.date] < 12)) {
        [self finishBackground:YES];
        return;
    }
    NSInteger hour, minute, lead;
    if (![self settingsHour:&hour minute:&minute lead:&lead]) {
        [self finishBackground:NO];
        return;
    }
    EKAuthorizationStatus status = [EKEventStore authorizationStatusForEntityType:EKEntityTypeEvent];
    if (status != EKAuthorizationStatusFullAccess) {
        if (status == EKAuthorizationStatusNotDetermined && active) {
            self.calculating = YES;
            [self.events requestFullAccessToEventsWithCompletion:^(BOOL granted, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    self.calculating = NO;
                    if (granted) [self previewAutomatically:automatic];
                    else {
                        [self append:@"Calendar access required. Allow full Calendar access in Settings."];
                        [self finishBackground:NO];
                    }
                });
            }];
        } else {
            [self append:@"Full Calendar access unavailable."];
            [self finishBackground:NO];
        }
        return;
    }
    self.calculating = YES;
    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    NSDate *now = NSDate.date;
    NSDate *tomorrow = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:[calendar startOfDayForDate:now] options:0];
    NSDate *end = [calendar dateBySettingHour:12 minute:0 second:0 ofDate:tomorrow options:0];
    // EventKit querying runs outside the main/UI thread.
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSPredicate *predicate = [self.events predicateForEventsWithStartDate:tomorrow endDate:end calendars:nil];
        NSMutableArray *starts = [NSMutableArray array];
        for (EKEvent *event in [self.events eventsMatchingPredicate:predicate]) {
            if (event.allDay || event.status == EKEventStatusCanceled || !event.startDate) continue;
            BOOL declined = NO;
            for (EKParticipant *person in event.attendees) {
                if (person.isCurrentUser && person.participantStatus == EKParticipantStatusDeclined) declined = YES;
            }
            if (!declined) [starts addObject:event.startDate];
        }
        NSDictionary *plan = DBWakePlan(calendar, now, starts, lead, hour, minute);
        dispatch_async(dispatch_get_main_queue(), ^{
            self.calculating = NO;
            // An expired background task or disabled switch must not initiate a late write.
            if (automatic && (!self.automaticSwitch.on ||
                (UIApplication.sharedApplication.applicationState != UIApplicationStateActive && !self.backgroundCompletion))) return;
            NSDate *wake = plan[@"wake"];
            if (![calendar isDate:wake inSameDayAsDate:tomorrow] || [wake timeIntervalSinceDate:NSDate.date] < 300) {
                [self append:@"Calculated wake time is outside tomorrow or too close."];
                [self finishBackground:NO];
                return;
            }
            self.wake = wake;
            self.plannedAt = NSDate.date;
            self.applyButton.enabled = YES;
            if (!automatic) {
                [self append:[NSString stringWithFormat:@"Tomorrow %@",
                    [NSDateFormatter localizedStringFromDate:wake dateStyle:NSDateFormatterShortStyle timeStyle:NSDateFormatterShortStyle]]];
                return;
            }
            // Record an attempt independently from a verified save. A failed write can
            // retry in the next local hour, or immediately for a changed target.
            NSString *key = [NSString stringWithFormat:@"%ld:%.0f", (long)floor(now.timeIntervalSince1970 / 3600), wake.timeIntervalSince1970];
            NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
            if ([key isEqual:[defaults stringForKey:@"lastAutomaticAttempt"]]) {
                [self finishBackground:YES];
                return;
            }
            [defaults setObject:key forKey:@"lastAutomaticAttempt"];
            self.pendingWake = wake;
            self.requestOutstanding = YES;
            self.applyButton.enabled = NO;
            [self append:[NSString stringWithFormat:@"Automatic native request for %@",
                [NSDateFormatter localizedStringFromDate:wake dateStyle:NSDateFormatterShortStyle timeStyle:NSDateFormatterShortStyle]]];
            if (!DB27Submit(wake)) {
                [defaults removeObjectForKey:@"lastAutomaticAttempt"];
                self.requestOutstanding = NO;
                [self append:@"Native writer busy. Automatic attempt deferred."];
                [self finishBackground:NO];
            }
        });
    });
}
- (void)confirmApply {
    if (!self.wake || self.requestOutstanding) return;
    if ([NSDate.date timeIntervalSinceDate:self.plannedAt] > 600) {
        [self append:@"Preview expired. Read Calendar again."];
        self.wake = nil;
        self.applyButton.enabled = NO;
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Apply tomorrow’s native wake-up?"
        message:[NSDateFormatter localizedStringFromDate:self.wake dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterShortStyle]
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Apply" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        self.requestOutstanding = YES;
        self.applyButton.enabled = NO;
        self.pendingWake = self.wake;
        if (!DB27Submit(self.wake)) {
            [self append:@"Native writer is still waiting for its previous completion."];
            self.requestOutstanding = NO;
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Daybreak" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)copyReport {
    NSString *text = self.report.text;
    UIPasteboard.generalPasteboard.string = text;
    [self message:[UIPasteboard.generalPasteboard.string isEqualToString:text] ?
        @"Copied and verified." : @"Copy verification failed. Use Share or Save."];
}
- (void)shareReport {
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[self.report.text] applicationActivities:nil];
    share.popoverPresentationController.sourceView = self.view;
    [self presentViewController:share animated:YES completion:nil];
}
- (void)saveReport {
    NSURL *url = [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES] URLByAppendingPathComponent:@"Daybreak-diagnostics.txt"];
    NSError *error = nil;
    if (![self.report.text writeToURL:url atomically:YES encoding:NSUTF8StringEncoding error:&error]) {
        [self message:@"Could not prepare diagnostic file."];
        return;
    }
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForExportingURLs:@[url] asCopy:YES];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    [self message:urls.count ? @"Export completed." : @"No export destination returned."];
}
@end

@interface DB27AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) DB27ViewController *controller;
@end
@implementation DB27AppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    [BGTaskScheduler.sharedScheduler registerForTaskWithIdentifier:DB27RefreshIdentifier usingQueue:dispatch_get_main_queue() launchHandler:^(__kindof BGTask *task) {
        [self.controller loadViewIfNeeded];
        task.expirationHandler = ^{
            dispatch_async(dispatch_get_main_queue(), ^{ [self.controller expireBackground]; });
        };
        if ([NSUserDefaults.standardUserDefaults boolForKey:@"automaticEnabled"]) DB27ScheduleRefresh();
        [self.controller runBackgroundWithCompletion:^(BOOL success) { [task setTaskCompletedWithSuccess:success]; }];
    }];
    self.controller = [DB27ViewController new];
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:self.controller];
    [self.window makeKeyAndVisible];
    return YES;
}
- (void)applicationDidBecomeActive:(UIApplication *)application {
    [self.controller automaticTick];
}
- (void)applicationDidEnterBackground:(UIApplication *)application {
    if ([NSUserDefaults.standardUserDefaults boolForKey:@"automaticEnabled"]) DB27ScheduleRefresh();
}
@end
int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(DB27AppDelegate.class)); }
}
