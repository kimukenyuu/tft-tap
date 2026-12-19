#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>
#import "ClickPolicy.h"

// The event tap and delayed releases share the main run loop.
static CFMachPortRef eventTap;
static CGEventRef pendingRelease;
static uint64_t downTime, releaseGeneration;
static pid_t ownerPID;
static NSUInteger adjustedCount;

static pid_t activeGamePID(void) {
    NSRunningApplication *app = NSWorkspace.sharedWorkspace.frontmostApplication;
    return gamePID(app.bundleIdentifier, app.processIdentifier);
}

static void sendPendingRelease(void) {
    if (!pendingRelease) return;

    CGEventRef event = pendingRelease;
    pendingRelease = NULL;
    CGEventSetTimestamp(event, clock_gettime_nsec_np(CLOCK_UPTIME_RAW));
    if (activeGamePID() == ownerPID) {
        CGEventPost(kCGSessionEventTap, event);
    } else {
        // Finish the click in TFT even if the user has switched apps.
        CGEventPostToPid(ownerPID, event);
    }
    CFRelease(event);
}

static CGEventRef handleMouse(CGEventTapProxy proxy, CGEventType type,
                              CGEventRef event, void *context) {
    switch (type) {
        case kCGEventTapDisabledByTimeout:
        case kCGEventTapDisabledByUserInput:
            sendPendingRelease();
            downTime = 0;
            CGEventTapEnable(eventTap, true);
            break;
        case kCGEventRightMouseDown:
            sendPendingRelease();
            ownerPID = activeGamePID();
            downTime = ownerPID ? CGEventGetTimestamp(event) : 0;
            break;
        case kCGEventRightMouseDragged:
            downTime = 0;
            break;
        case kCGEventRightMouseUp: {
            uint64_t start = downTime;
            downTime = 0;
            if (!start || !shouldDelayRelease(ownerPID, activeGamePID(), start,
                                              CGEventGetTimestamp(event))) break;

            pendingRelease = CGEventCreateCopy(event);
            if (!pendingRelease) break;

            // A timer from a previous tap must never release a newer click.
            uint64_t token = ++releaseGeneration;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 60 * NSEC_PER_MSEC),
                           dispatch_get_main_queue(), ^{
                if (token == releaseGeneration) sendPendingRelease();
            });
            adjustedCount++;
            return NULL;
        }
        default:
            break;
    }
    return event;
}

static void installEventTap(void) {
    CGEventMask mask = CGEventMaskBit(kCGEventRightMouseDown)
                     | CGEventMaskBit(kCGEventRightMouseUp)
                     | CGEventMaskBit(kCGEventRightMouseDragged);
    eventTap = CGEventTapCreate(kCGSessionEventTap, kCGHeadInsertEventTap,
                                kCGEventTapOptionDefault, mask, handleMouse, NULL);
    if (!eventTap) return;

    CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(NULL, eventTap, 0);
    CFRunLoopAddSource(CFRunLoopGetMain(), source, kCFRunLoopCommonModes);
    CFRelease(source);
}

@interface Controller : NSObject <NSApplicationDelegate>
@property (strong) NSStatusItem *item;
@property (strong) NSMenuItem *status;
@property (strong) NSMenuItem *counter;
@end

@implementation Controller
- (void)refresh {
    BOOL trusted = AXIsProcessTrusted();
    if (!eventTap && trusted) installEventTap();

    BOOL active = eventTap && activeGamePID();
    if (!eventTap) {
        self.status.title = trusted ? @"Connection failed · Restart TFT Tap"
                                    : @"Accessibility permission required";
    } else {
        self.status.title = active ? @"Active in TFT" : @"Waiting for TFT";
    }
    self.item.button.toolTip = [@"TFT Tap · " stringByAppendingString:self.status.title];
    self.counter.title = [NSString stringWithFormat:@"Clicks adjusted: %lu",
                          (unsigned long)adjustedCount];
}

- (void)openSettings:(id)sender {
    NSString *url = @"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility";
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:url]];
}

// Reopening from Finder also works when the menu bar is crowded.
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)visible {
    [self refresh];
    NSStatusItem *icon = self.item;
    icon.visible = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        [icon.menu popUpMenuPositioningItem:nil atLocation:NSEvent.mouseLocation inView:nil];
    });
    return NO;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    // Ask AppKit for a slot near the clock on first launch. A saved position wins.
    [NSUserDefaults.standardUserDefaults registerDefaults:@{
        @"NSStatusItem Preferred Position TFTTapRight": @160
    }];
    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    self.item.autosaveName = @"TFTTapRight";
    self.item.visible = YES;
    self.item.button.accessibilityLabel = @"TFT Tap";
    self.item.button.imagePosition = NSImageOnly;
    self.item.button.image = [NSImage imageWithSystemSymbolName:@"rectangle.and.hand.point.up.left"
                                                accessibilityDescription:@"TFT Tap"]
        ?: [NSImage imageWithSystemSymbolName:@"hand.tap" accessibilityDescription:@"TFT Tap"];
    if (!self.item.button.image) {
        self.item.button.imagePosition = NSNoImage;
        self.item.button.title = @"T";
    }
    NSMenu *menu = [NSMenu new];
    self.status = [menu addItemWithTitle:@"TFT Tap" action:nil keyEquivalent:@""];
    self.counter = [menu addItemWithTitle:@"" action:nil keyEquivalent:@""];
    [menu addItemWithTitle:@"Open Accessibility Settings"
                    action:@selector(openSettings:) keyEquivalent:@""].target = self;
    [menu addItemWithTitle:@"Quit TFT Tap" action:@selector(terminate:) keyEquivalent:@"q"].target = NSApp;
    self.item.menu = menu;

    [self refresh];
    if (!AXIsProcessTrusted()) {
        NSDictionary *options = @{(__bridge NSString *)kAXTrustedCheckOptionPrompt: @YES};
        AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
    }
    [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) {
        [self refresh];
    }];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    sendPendingRelease();
}
@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        static Controller *controller;
        controller = [Controller new];
        app.delegate = controller;
        [app run];
    }
    return 0;
}
