#ifndef lowlevel_h
#define lowlevel_h
#include <stdbool.h>
#include <IOKit/IOReturn.h>

double zoneInputIdleSeconds(void);
bool zoneDisplaySleepAllowed(void);
void sleepDisplay(void);
bool setZoneDisplayAwake(double seconds);
IOReturn wakeDisplay(void);
int SACLockScreenImmediate(void);

#endif /* lowlevel_h */
