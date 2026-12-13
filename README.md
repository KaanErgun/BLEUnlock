# BLEUnlock

## Please note that I don't distribute this app on the Mac App Store. You can find it here for free! 

![Github All Releases](https://img.shields.io/github/downloads/ts1/BLEUnlock/total.svg)
[![Buy me a coffee](img/buymeacoffee.svg)](https://www.buymeacoffee.com/tsone)

BLEUnlock is a small menu bar utility that locks and unlocks your Mac by proximity of your iPhone, Apple Watch, or any other Bluetooth Low Energy device.

This document is also available in [Japanese (日本語版はこちら)](README.ja.md).

## Features

- No iPhone app is required
- Works with any BLE devices that periodically transmits signal from [static MAC address](#notes-on-mac-address)
- Unlocks your Mac for you when the BLE device is near your Mac, without entering password
- Locks your Mac when the BLE device is away from your Mac
- Optionally runs your own script upon lock/unlock
- Optionally wakes from display sleep
- Optionally pauses and unpauses music/video playback when you're away and back
- Password is securely stored in Keychain

## Requirements

- A Mac with Bluetooth Low Energy support
- macOS 12 (Monterey) or later for this fork
- iPhone 5s or newer, Apple Watch (all), or another BLE device that has [static MAC address](#notes-on-mac-address) and transmits signal periodically

## Installation

The installation commands below install the original upstream app. Fork source builds use
`./scripts/check.sh`; distribution and signing changes are planned separately.

### Using Homebrew Cask

```
brew install bleunlock
```

### Manual installation

Download the zip file from [Releases](https://github.com/ts1/BLEUnlock/releases), unzip and move to the Applications folder.

## Setting up

On the first launch, it asks for the following permissions, which you must grant:

Permission | Description
-----------|---
Bluetooth | Obviously, Bluetooth access is required. Choose *OK*.
Accessibility | This is required to unlock the locked screen. Click *Open System Preferences*, click the lock icon on the bottom left to unlock, and turn on BLEUnlock.
Keychain | (Not always asked) If asked, you have to choose **Always Allow** because it is required while the screen is locked.
Notification | (Optional) BLEUnlock shows a message on the lock screen when it locks the screen. It is helpful to know if it's working properly. Additionally, to see the message on the lock screen, you need to set *Show previews* to *always* in the *Notification* preference pane. 

> NOTE: The number of permissions required increases with each version of macOS, so if you are using an older OS, you may not be asked for one or more permissions.

Then it asks your login password to unlock the lock screen.
It will be stored safely in Keychain. 

Click the menu bar icon and select **Status → Device**. Choose your device from the
scan results. Scanning for other devices stops when you close the list.

On macOS 12 and later, the panel groups controls into three tabs.

- **Status** shows the selected device, live signal and proximity state. Click **Auto-lock**
  or **Auto-unlock** to change the default threshold. The meter shows signal strength from
  −100 to −30 dBm. A reading of −50 dBm is stronger than −80 dBm.
- **Behavior** controls the lock delay, signal timeout, wake options, playback and display.
  With **Wake without Unlocking** enabled, the second threshold is labeled **Wake only**.
- **Settings** contains passive scanning, the scan filter, launch at login, password and About.

**Lock Screen Now** is available on every tab. Right-click or Control-click the menu
bar icon to open the classic menu with the option names listed below.

### Combining devices on macOS 12 or later

Open **Status → Edit rule…**. Your existing device stays selected until you save a change.
Use **Add device** to select another nearby device. Edit each name to make the rule
easy to read. Each device can appear once.

- **All (AND)** requires every member of a group to be nearby.
- **At least one (OR)** keeps the group nearby while any member is nearby.
- For **Watch AND (Phone OR Headphones)**, choose **All** at the top, add the watch,
  then click **Add group**. Inside the group, choose **At least one** and add the
  phone and headphones. Check the summary and click **Save**.

**Status** shows the rule result and each device's signal. The lock delay and timeout
are shared settings, with a separate timer for each device. A weak signal starts that device's lock delay.
A missing signal counts as away after its timeout. A pending result cannot trigger a Bluetooth unlock.
An active disconnect, a reading below the lock threshold or ten seconds without a
fresh sample revokes that device's permission to wake or unlock immediately.
Lock delay and signal timeout continue to apply to locking. After a complete
match, an undecided alternative cannot postpone locking indefinitely. The
no-signal timeout limits this wait. **In between** indicates a current reading
that has not established proximity.

When the rule becomes false, normal auto-lock settings apply. When it becomes true,
normal wake and unlock settings apply. After **Lock Screen Now**, Bluetooth unlock
requires the rule to become false and then true. **Unlock by location** can
unlock the Mac independently of this rule in a confirmed safe zone.

To return to a single device, remove the extra devices and empty groups, then save.
**Cancel** discards edits. If a saved rule cannot be read, open the editor and save a
new one to resume monitoring.

#### Tuning each device

In **Status → Edit rule…**, check the signal next to each device at your desk and
again where you want the Mac to lock. A watch and a phone can report different
strengths at the same distance. Choose **Lock** and **Unlock** for each device
between −95 and −30 dBm. Use the arrows for 1 dBm steps. For example, with **Lock**
at −80 and **Unlock** at −60, the average must stay below −80 for the lock delay
to mark that device away. A reading of −60 or stronger marks it nearby.
Choose an unlock threshold at least as high as the lock threshold.

Changing either value and clicking **Save** stores both values for that device.
Other devices keep their settings. **Use defaults** followed by **Save** makes
the device follow the general settings again. Disabling an action globally keeps
it off for every device, including devices with custom thresholds.

### Safe zone on macOS 12 or later

Open **Status → Safe zone** at the place you want to use. Click **Use current location**
to request location access. Check the center and reported accuracy, then choose a
radius from 50 to 2,000 meters. The initial radius is 200 meters. Review the
options below before saving. The center requires a reading at most ten seconds old.
If a request fails or two readings disagree at the same timestamp, wait for a new reading. BLEUnlock stores one zone on this Mac and keeps no
location history.

**Auto-lock inside this zone** starts off. BLEUnlock pauses automatic locking only
when the distance from the center plus the current horizontal accuracy fits inside
the radius. The app requests a location once a minute while the exception is active
and refreshes it after wake. It uses the most recent valid measurement, so a boundary
crossing may take time to detect. Missing permission, an error, a measurement at
least two minutes old or an uncertain boundary restores normal locking.

If your devices are still away, leaving the zone, removing it or turning on
**Auto-lock inside this zone** can lock the Mac immediately. Bringing the required
devices back cancels a pending lock. The two options below are independent.
They are available only while **Auto-lock inside this zone** is off. Removing
the zone or turning on auto-lock inside it stops location checks and clears
both options.

#### Unlock by location

New zones start with **Unlock by location** selected. To allow it, click
**Save**, review the warning and confirm **Unlock by location**. Changing
the center or radius with this option on requires confirmation again.

To use only your Bluetooth rule for unlocking, turn this option off before
saving. Existing zones retain their previous choice. If you never enabled
location unlock for a saved zone, it stays off.

**Anyone nearby could use your Mac.** An inaccurate location estimate can put
the Mac inside the zone by mistake. BLEUnlock may unlock it again even after
**Lock Screen Now**. Disable auto-unlock before leaving the Mac unattended.

- A password unlock based on location requires an inside reading no more than
  10 seconds old. No nearby Bluetooth device is required. **Unlock RSSI → Disable**
  and **Wake without Unlocking** each block automatic password entry.
- Once BLEUnlock detects an exit, loses location permission or can no longer
  confirm the Mac is inside, the exception ends and normal rules apply.

Automatic unlocking is not guaranteed. Use this only in a single signed-in user
session. It cannot sign you in after a restart, unlock FileVault or wake a
sleeping Mac with the lid closed.

#### Keep display awake

**Keep display awake** is off by default for new and existing zones. When
both this option and **Auto-lock inside this zone** are off, BLEUnlock asks
macOS to put the display to sleep **2 minutes after your last input**. It does
this only while it can confirm the Mac is inside. If another app is keeping
the display awake, BLEUnlock waits. **Your system-wide display sleep settings
stay unchanged.**

In this mode, the display stays asleep even with **Wake on Proximity** enabled.
Neither a Bluetooth signal nor a location update dismisses the screen saver.
When you wake the display or dismiss the screen saver, BLEUnlock can try again
if your settings and the applicable location or Bluetooth rule allow unlocking.

Turn this option on to keep the display awake while idle. BLEUnlock requests
a time-limited `PreventUserIdleDisplaySleep` assertion while the Mac is inside.
This can use more battery. Keeping the display awake alone never grants
permission to unlock the Mac.

## Options

Option | Description
-------|---
Lock Screen Now | Locks the screen even if your devices are nearby. In a confirmed safe zone, **Unlock by location** can unlock it again without a change in proximity.
Unlock RSSI | Bluetooth signal strength to unlock. Larger value indicates that the BLE device needs to be closer to the Mac to unlock. Choose *Disable* to disable unlocking.
Lock RSSI | Bluetooth signal strength to lock. Smaller value indicates that the BLE device needs to be farther away from the Mac to lock. Choose *Disable* to disable locking.
Delay to Lock | Duration of time before it locks the Mac when it detects that the BLE device is away. If the BLE device comes closer within that time, no lock will occur.
No-Signal Timeout | Time between last signal reception and locking. If you experience frequent "Signal is lost" locking, increase this value.
Wake on Proximity | Wakes the display when your devices approach. While a safe zone pauses auto-lock and **Keep display awake** is off, the display stays asleep.
Wake without Unlocking | BLEUnlock will not unlock the Mac when the display wakes up from sleep, whether automatically via "Wake on Proximity" or manually. This allows for compatibility with the macOS built-in unlock with Apple Watch feature (which can operate immediately after BLEUnlock wakes the screen), or if you just prefer the lock screen to appear more quickly but don't want it to auto-unlock.
Pause "Now Playing" while Locked | On lock/unlock, BLEUnlock pauses/unpauses playback of music or video (including Apple Music, QuickTime Player and Spotify) that is controlled by *Now Playing* widget or the ⏯ key on the keyboard.
Use Screensaver to Lock | If this option is set, BLEUnlock launches screensaver instead of locking. For this option to work properly, you need to set *Require password **immediately** after sleep or screen saver begins* option in *Security & Privacy* preference pane.
Turn Off Screen on Lock | Turn off the display immediately when locking.
Set Password... | If you changed your login password, use this.
Passive Mode | By default it actively tries to connect to the BLE device and read the RSSI. Most of the time, the default is recommended and works stably. However, if you are using other Bluetooth things like keyboard, mouse, track pad or most notably Bluetooth Personal Hotspot, the default mode may interfere with each other. 2.4GHz WiFi may interfere as well. If you are experiencing instability of Bluetooth, turn on Passive Mode.
Launch at Login | Launches BLEUnlock when you login.
Set Minimum RSSI | Devices with RSSI below this value will not be displayed in the device scan list. Enter a whole number from -100 to -1; blank or invalid input keeps the current value.

**Display sleep and system sleep are different.** Wake on Proximity requires the
Mac to remain awake and receive BLE samples. BLEUnlock cannot guarantee wake
from full system sleep. After the Mac wakes, a Bluetooth unlock requires fresh
device readings. A safe-zone unlock requires a new location check.

## Security model

BLE signal strength is a convenience signal, not proof of identity or distance.
Advertisements can be imitated, and signal strength changes with interference and obstacles.
This app does not verify whether an Apple Watch is on your wrist or unlocked; a nearby
charging Watch can still satisfy the proximity threshold.

Automatic unlocking reads your login password from Keychain and posts it as system-wide
keyboard events. The app checks the lock state before each password chunk and Return,
but the check and delivery are not atomic. A concurrent Watch/Touch ID unlock can still
change focus, so these checks do not eliminate the password-exposure race. Keychain
storage does not protect the password once it is being typed.

For a safer configuration, set **Unlock RSSI → Disable**, or enable **Wake without
Unlocking** and let macOS handle authentication with Touch ID or Apple Watch.

## Diagnostics

Build and run local checks with:

```sh
./scripts/check.sh
```

The gate compiles the app without signing, tests decision policies and selected runtime
methods with synthetic inputs, and checks localization parity. It does not prove real
Bluetooth, loginwindow, Keychain, permission, or signed-installation behavior.

Read diagnostic events from a running build:

```sh
log show --predicate 'subsystem == "jp.sone.BLEUnlock"' --last 1h --info
```

Categories include `ble`, `lock`, `unlock`, `update`, and `device_info`. Add `--debug`
when investigating rejected RSSI samples. Events contain fixed reasons, numeric RSSI,
and status codes; they exclude passwords, device names, MAC addresses, UUIDs, and raw
error descriptions. Review diagnostic output before sharing it.

`password_typed` means events were posted, not that loginwindow accepted them.
`unlock_ok source=notification` records a system unlock notification, including manual
or Apple Watch unlocks. Wake attempts stop after one immediate request and at most two
retries, five seconds apart; macOS controls when the resulting user-activity assertion
expires according to the display-sleep setting.

## Troubleshooting

### Can't find my device in the list

If your BLE device is not from Apple, BLEUnlock may not able to find the device name.
If that is the case, your device is displayed as a UUID (long hexadecimal numbers and hyphens).
To identify the device, try moving the device closer to or farther away from the Mac and see if the RSSI (dB value) changes accordingly.

If you don't see *any* device in the list, try resetting the Bluetooth module as described below.

### It fails to unlock

Make sure BLEUnlock is turned on in *System Preferences* > *Security & Privacy* > *Privacy* > *Accessibility*.
If it is already on, try turning it off and on again.

If it asks for permission to access its own password in Keychain, you must choose *Always Allow*, because it is needed while the screen is locked.

### "Signal is lost" occurs frequently

Increase *No-Signal Timeout*.
Or try *Passive Mode*.

### My Bluetooth keyboard, mouse, Personal Hotspot, or whatever Bluetooth, went nuts!

Firstly, Shift + Option + Click the Bluetooth icon in the menubar or Control Center, then click *Reset the Bluetooth module*.

In macOS 12 Monterey, this option is no longer available.
Instead, type the command below in Terminal to reset the Bluetooth module:

```
sudo pkill bluetoothd
```

This command will ask your login password.

If the problem persists, turn on *Passive Mode*.

## Notes on MAC address

Unlike classic Bluetooth, Bluetooth Low Energy devices can use *private* MAC address.
That private address can be random, and can be changed from time to time.

Recent smart devices, both iOS and Android, tend to use private addresses that change every 15 minutes or so. This is probably to prevent tracking.

On the other hand, in order for BLEUnlock to track your device, its MAC address must be static.

Fortunately, on Apple devices, if you are signed in with the same Apple ID as your Mac, the MAC address is resolved to the true (public) address.

For other devices, including Android, the way to resolve the address is unknown.
If your non-Apple device changes its MAC address over time, unfortunately BLEUnlock can't support it.

To check if the MAC address is resolved correctly, compare the MAC address displayed in the *Device* scan list of BLEUnlock with the one that is displayed on your device.

## Run script on lock/unlock

On locking and unlocking, BLEUnlock runs a script located here:

```
~/Library/Application Scripts/jp.sone.BLEUnlock/event
```

The app waits for macOS to confirm the lock or unlock before running the script.
The `unlocked` event requires a password submission followed by a confirmed
unlock within two seconds. macOS does not identify a concurrent Touch ID or
Apple Watch unlock, so the event is an estimate of which method succeeded.

The first argument identifies the event. With one device, the script also receives
the last RSSI as a second argument when available. Multi-device rules
send only the event, since each device has its own RSSI.

|Event|Argument|
|-----|--------|
|Locked by BLEUnlock because of low RSSI|`away`|
|Locked by BLEUnlock because of no signal|`lost`|
|Unlocked by BLEUnlock|`unlocked`|
|Unlocked manually|`intruded`|

> NOTE: for `intruded` event works properly, you have to set *Require password **immediately** after sleep* in *Security & Privacy* preference pane.

### Example

Here is an example script which sends a LINE Notify message, with a photo of the person in front of the Mac when it is unlocked manually.

```sh
#!/bin/bash

set -eo pipefail

LINE_TOKEN=xxxxx

notify() {
    local message=$1
    local image=$2
    if [ "$image" ]; then
        img_arg="-F imageFile=@$image"
    else
        img_arg=""
    fi
    curl -X POST -H "Authorization: Bearer $LINE_TOKEN" -F "message=$message" \
        $img_arg https://notify-api.line.me/api/notify
}

capture() {
    open -Wa SnapshotUnlocker
    ls -t /tmp/unlock-*.jpg | head -1
}

case $1 in
    away)
        notify "$(hostname -s) is locked by BLEUnlock because iPhone is away."
        ;;
    lost)
        notify "$(hostname -s) is locked by BLEUnlock because signal is lost."
        ;;
    unlocked)
        #notify "$(hostname -s) is unlocked by BLEUnlock."
        ;;
    intruded)
        notify "$(hostname -s) is manually unlocked." $(capture)
        ;;
esac
```

`SnapshotUnlocker` is an .app created with Script Editor with this script:

```
do shell script "/usr/local/bin/ffmpeg -f avfoundation -r 30 -i 0 -frames:v 1 -y /tmp/unlock-$(date +%Y%m%d_%H%M%S).jpg"
```

This app is required because BLEUnlock does not have Camera permission.
Giving permission to this app resolves the problem.

## Funding

The annual Apple Developer Program fee is funded by donations.

If you like this app, I'd appreciate it if you could make a donation via [Buy Me a Coffee](https://www.buymeacoffee.com/tsone) or [PayPal Me](https://www.paypal.com/paypalme/my/profile) so I can keep up.

## Credits

- [peiit](https://github.com/peiit): Chinese translation
- [wenmin-wu](https://github.com/wenmin-wu): Minimum RSSI and moving average
- [stephengroat](https://github.com/stephengroat): CI
- [joeyhoer](https://github.com/joeyhoer): Homebrew Cask
- [Skyearn](https://github.com/Skyearn): Big Sur style icon
- [cyberclaus](https://github.com/cyberclaus): German, Swedish, Norwegian (Bokmål) and Danish localizations
- [alonewolfx2](https://github.com/alonewolfx2): Turkish localization
- [wernjie](https://github.com/wernjie): Wake without Unlocking
- [tokfrans03](https://github.com/tokfrans03): Language fixes


Icons are based on SVGs downloaded from materialdesignicons.com.
They are originally designed by Google LLC and licensed under Apache License version 2.0.

## License

MIT

Copyright © 2019-2022 Takeshi Sone.
