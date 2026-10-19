#ifndef lowlevel_h
#define lowlevel_h
#include <stdbool.h>
#include <IOKit/IOReturn.h>

void sleepDisplay(void);
IOReturn wakeDisplay(void);
int SACLockScreenImmediate(void);

#endif /* lowlevel_h */
