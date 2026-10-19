# BLEUnlock (KaanErgun fork)

macOS menu-bar app: locks/unlocks the Mac by BLE proximity of an iPhone/Apple Watch.
Fork of `ts1/BLEUnlock` (MIT, abandoned upstream since 2024-07). Personal work →
`github.com/KaanErgun/BLEUnlock`.

- Current status / next step: `docs/STATUS.md` (the only living status doc).
- Roadmap, issue/PR triage: `docs/PLAN.md`.

## Rules

- Gate: `./scripts/check.sh` (unsigned Debug `xcodebuild`, ~15 s). There is **no test
  target**; a green gate proves compilation only.
- Remotes: `origin` = fork, `upstream` = ts1. Branch stays `master` to match upstream.
- GitHub Actions is disabled on the fork via API; never re-enable, never add workflows.
- Upstream `master` still contains `.github/workflows/`; when merging upstream, keep it deleted.

## Traps

- Xcode 27 rejects deployment targets below 12.0; the project is on 12.0.
- The BLEUnlock target has a run-script phase that bumps `CFBundleVersion` in the tracked
  `BLEUnlock/Info.plist`. It is guarded by `[ "$ACTION" = install ]` so only archives bump it;
  removing the guard makes every build dirty the tree.
- Unlock works by posting the user's password as system-wide `CGEvent` keystrokes
  (`fakeKeyStrokes` in `BLEUnlock/AppDelegate.swift`). Anything typed lands in whatever has
  focus — any change on this path must keep re-checking lock state (upstream #182).
- Signing team `42LGPQYC7M`, bundle id `jp.sone.BLEUnlock` and the `release` script still
  belong to ts1's Apple account. Changing the bundle id orphans Keychain password,
  UserDefaults and login item — decision pending (see `docs/PLAN.md` §9).
- `MediaRemote.h` is a private framework; pause/play is broken on recent macOS (#174, #151).
