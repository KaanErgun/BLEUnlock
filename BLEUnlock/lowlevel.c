#include "lowlevel.h"
#include <CoreFoundation/CFNumber.h>
#include <CoreGraphics/CGEventSource.h>
#include <IOKit/pwr_mgt/IOPMLib.h>
#include <IOKit/IOKitLib.h>
#include <math.h>

IOReturn wakeDisplay(void)
{
    static IOPMAssertionID assertionID;
    return IOPMAssertionDeclareUserActivity(CFSTR("BLEUnlock"), kIOPMUserActiveLocal, &assertionID);
}

double zoneInputIdleSeconds(void)
{
    // Only query elapsed time. No event tap or input contents are needed.
    return CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateCombinedSessionState, kCGAnyInputEventType);
}

bool zoneDisplaySleepAllowed(void)
{
    CFDictionaryRef status = NULL;
    if (IOPMCopyAssertionsStatus(&status) != kIOReturnSuccess || !status) return false;
    // Respect video players and presentations. A system-only assertion can coexist with display sleep.
    CFNumberRef level = CFDictionaryGetValue(status, kIOPMAssertPreventUserIdleDisplaySleep);
    int value = 0;
    bool allowed = level && CFGetTypeID(level) == CFNumberGetTypeID() &&
        CFNumberGetValue(level, kCFNumberIntType, &value) && value == 0;
    CFRelease(status);
    return allowed;
}

void sleepDisplay(void)
{
    io_registry_entry_t reg = IORegistryEntryFromPath(kIOMainPortDefault, "IOService:/IOResources/IODisplayWrangler");
    if (reg) {
        IORegistryEntrySetCFProperty(reg, CFSTR("IORequestIdle"), kCFBooleanTrue);
        IOObjectRelease(reg);
    }
}

// Called on the main thread. The OS deadline still applies if our run loop stalls.
bool setZoneDisplayAwake(double seconds)
{
    static IOPMAssertionID current = kIOPMNullAssertionID;
    CFStringRef name = CFSTR("BLEUnlock Safe Zone");
    bool enable = isfinite(seconds) && seconds > 0;

    // TimeoutActionRelease can leave a stale ID. Never touch a reused assertion.
    if (current != kIOPMNullAssertionID) {
        CFDictionaryRef properties = IOPMAssertionCopyProperties(current);
        CFTypeRef owner = properties ? CFDictionaryGetValue(properties, kIOPMAssertionNameKey) : NULL;
        if (!owner || !CFEqual(owner, name)) current = kIOPMNullAssertionID;
        if (properties) CFRelease(properties);
    }
    if (enable && current != kIOPMNullAssertionID) {
        CFNumberRef timeout = CFNumberCreate(NULL, kCFNumberDoubleType, &seconds);
        if (timeout) {
            IOReturn result = IOPMAssertionSetProperty(current, kIOPMAssertionTimeoutKey, timeout);
            CFRelease(timeout);
            if (result == kIOReturnSuccess) return true;
        }
    }
    if (current != kIOPMNullAssertionID) {
        // Expiry can race with an explicit release or a failed renewal.
        IOReturn result = IOPMAssertionRelease(current);
        if (result != kIOReturnSuccess && result != kIOReturnNotFound &&
            result != kIOReturnBadArgument) return false;
        current = kIOPMNullAssertionID;
    }
    if (!enable) return isfinite(seconds);

    IOPMAssertionID created = kIOPMNullAssertionID;
    IOReturn result = IOPMAssertionCreateWithDescription(
        kIOPMAssertPreventUserIdleDisplaySleep, name, NULL, NULL, NULL,
        seconds, kIOPMAssertionTimeoutActionRelease, &created);
    if (result != kIOReturnSuccess) return false;
    current = created;
    return true;
}
