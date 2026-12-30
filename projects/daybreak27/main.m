#import <UIKit/UIKit.h>
#import <EventKit/EventKit.h>
#import "DBNativeSleep.h"
#import "DBPlanner.h"

@interface DB27ViewController : UIViewController <UIDocumentPickerDelegate>
@property EKEventStore *events;
@property UITextView *report;
@property UITextField *lead;
@property UITextField *fallback;
@property NSDate *wake;
@property NSDate *plannedAt;
@property UIButton *applyButton;
@property BOOL requestOutstanding;
@property NSMutableArray<UIButton *> *actionButtons;
@end

@implementation DB27ViewController
- (void)append:(NSString *)text {
    NSAssert(NSThread.isMainThread, @"UI must run on main");
    self.report.text = [self.report.text stringByAppendingFormat:@"\n%@", text];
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
    UILabel *settings = [UILabel new];
    settings.text = @"Preparation minutes and fallback wake time (24h)";
    settings.numberOfLines = 0;
    [stack addArrangedSubview:settings];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    self.lead = [self field:@"Preparation minutes" value:[defaults stringForKey:@"lead"] ?: @"60"];
    self.fallback = [self field:@"Fallback HH:mm" value:[defaults stringForKey:@"fallback"] ?: @"08:30"];
    [stack addArrangedSubview:self.lead];
    [stack addArrangedSubview:self.fallback];
    [stack addArrangedSubview:[self button:@"Read Calendar and preview tomorrow" action:@selector(preview)]];
    self.applyButton = [self button:@"Apply native next wake-up" action:@selector(confirmApply)];
    self.applyButton.enabled = NO;
    [stack addArrangedSubview:self.applyButton];
    self.report = [UITextView new];
    self.report.editable = NO;
    self.report.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    self.report.text = [NSString stringWithFormat:
        @"Daybreak %@ (%@)\niOS %@ · %@\nNative Sleep compatibility build. Keep an existing backup alarm until Clock and Watch verification succeeds.",
        info[@"CFBundleShortVersionString"], info[@"CFBundleVersion"],
        UIDevice.currentDevice.systemVersion, UIDevice.currentDevice.model];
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
        strongSelf.requestOutstanding = NO;
        strongSelf.applyButton.enabled = strongSelf.wake != nil;
    });
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (![NSProcessInfo.processInfo.arguments containsObject:@"--verify-ui"]) return;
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
- (void)preview {
    if (self.requestOutstanding) return;
    self.wake = nil;
    self.applyButton.enabled = NO;
    NSInteger hour, minute, lead;
    if (![self settingsHour:&hour minute:&minute lead:&lead]) return;
    [self.events requestFullAccessToEventsWithCompletion:^(BOOL granted, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!granted) {
                [self append:[NSString stringWithFormat:@"Calendar permission unavailable (%@ %ld)",
                    error.domain ?: @"denied", (long)error.code]];
                return;
            }
            NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
            calendar.timeZone = NSTimeZone.localTimeZone;
            NSDate *now = NSDate.date;
            NSDate *tomorrow = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:[calendar startOfDayForDate:now] options:0];
            NSDate *end = [calendar dateBySettingHour:12 minute:0 second:0 ofDate:tomorrow options:0];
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
            NSDate *wake = plan[@"wake"];
            if (![calendar isDate:wake inSameDayAsDate:tomorrow] || [wake timeIntervalSinceDate:now] < 300) {
                [self append:@"Calculated wake time is outside tomorrow or too close. Adjust preparation time."];
                return;
            }
            self.wake = wake;
            self.plannedAt = now;
            self.applyButton.enabled = YES;
            [self append:[NSString stringWithFormat:@"Tomorrow %@ · %@ · lead %ld minutes",
                [NSDateFormatter localizedStringFromDate:wake dateStyle:NSDateFormatterShortStyle timeStyle:NSDateFormatterShortStyle],
                [plan[@"usedEvent"] boolValue] ? @"morning event" : @"fallback", (long)lead]];
        });
    }];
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
@property UIWindow *window;
@end
@implementation DB27AppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:[DB27ViewController new]];
    [self.window makeKeyAndVisible];
    return YES;
}
@end
int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(DB27AppDelegate.class)); }
}
