#ifndef lowlevel_h
#define lowlevel_h
#include <stdbool.h>
#include <IOKit/IOReturn.h>

void sleepDisplay(void);
bool setZoneDisplayAwake(double seconds);
IOReturn wakeDisplay(void);
int SACLockScreenImmediate(void);

#endif /* lowlevel_h */
