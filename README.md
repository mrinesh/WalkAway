<div align="center">

# WalkAway

**A gentle break reminder that lives in your Mac's menu bar.**

Every so often, WalkAway takes over your screens with a calm countdown and a nudge to stand up, stretch, hydrate, or rest your eyes.<br/>
The rest of the time it stays out of your way: it holds breaks until your calls end, resets when you've been away, and pauses your video when a break begins.

<img src="docs/images/break-overlay.jpg" alt="WalkAway's full-screen break: a night-sky background with a message and a countdown" width="760"/>

## ⬇️ Install in 10 seconds

**Open Terminal** (press **⌘ Space**, type `Terminal`, press Return), **paste this line**, and press Return:

```bash
curl -fsSL https://raw.githubusercontent.com/mrinesh/WalkAway/main/install.sh | bash
```

<a href="https://github.com/mrinesh/WalkAway/releases/latest/download/WalkAway.zip"><img src="https://img.shields.io/badge/Or_download_for_Mac-WalkAway.zip-0A84FF?style=for-the-badge&logo=apple&logoColor=white" alt="Download WalkAway for Mac" height="40"/></a>

<sub>Downloading the zip? It needs <a href="#option-2-download-it-yourself">one extra click</a> the first time you open it.</sub>

✅ Free and open source &nbsp;·&nbsp; ✅ No account &nbsp;·&nbsp; ✅ No permissions to grant &nbsp;·&nbsp; ✅ macOS 15.2+ on Apple Silicon and Intel

![License: MIT](https://img.shields.io/badge/license-MIT-green)
![macOS](https://img.shields.io/badge/macOS-15.2%2B-000000?logo=apple&logoColor=white)
![Menu bar app](https://img.shields.io/badge/type-menu%20bar%20app-5E5CE6)
[![Tests](https://github.com/mrinesh/WalkAway/actions/workflows/tests.yml/badge.svg)](https://github.com/mrinesh/WalkAway/actions/workflows/tests.yml)

</div>

---

## Why WalkAway

Long, unbroken stretches at a screen lead to eye strain, stiff shoulders, and slipping focus. Most break timers are easy to ignore, or they interrupt you at the worst moment. WalkAway is built to be hard to ignore when a break is due and invisible when it shouldn't bother you.

## Features

### A real break, not a notification
- **Full-screen overlay on every display** with an animated night-sky background, a large countdown, and a rotating motivational message.
- **30-second heads-up** toast before every break, so you can wrap up your thought.
- **Short and long breaks.** Short breaks can be skipped. Every **3rd break is a long one and can't be skipped**.
- **A soft chime** when the break ends.

### Smart enough to stay out of your way
- **Never interrupts a call.** Detects **Zoom**, **Microsoft Teams** and **Webex** calls, plus calls in your browser (**Google Meet**, Teams on the web, …) and apps like **Slack**, **Discord** and **FaceTime**. The timer keeps running (you're still at your screen), but if a break comes due mid-call it waits. When the call ends, you get a heads-up and the break starts 2 minutes later.
- **Pauses your media.** When a break starts, whatever is playing (a YouTube video in Safari, Music, Spotify, …) is paused, so it doesn't keep running behind the overlay. Media that's already paused stays paused.
- **Knows when you're away.** After a minute with no keyboard or mouse input, the countdown freezes, so a break never fires at an empty desk. Idle past your threshold and the cycle resets. It stays reset until you're back.
- **Counts screen-off time as a break.** If the screen saver, lock screen, display sleep or Mac sleep lasts 10 seconds or more, the cycle starts fresh.
- **Knows watching isn't idling.** Watching a video with no input still counts as screen time, so the timer keeps running.

### Comfortable to live with
- Lives in the menu bar only: no Dock icon, no windows.
- See time until the next break at a glance; pause or resume at any time.
- Optional **Launch at Login**.
- **One-click updates:** click *Check for Updates* in the popover.

## Install

WalkAway needs **macOS 15.2 or later** and runs on both Apple Silicon and Intel Macs.

### Option 1: One-line install (recommended)

1. Open **Terminal**: press **⌘ Space**, type `Terminal`, and press Return.
2. Paste this line and press Return:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/mrinesh/WalkAway/main/install.sh | bash
   ```

That's it. WalkAway starts right away. Look for the **walking figure** in your menu bar.

The [install script](install.sh) is about 50 lines and you're welcome to read it first. It downloads the latest release from this repo, copies `WalkAway.app` into your Applications folder, and opens it.

### Option 2: Download it yourself

1. Download **WalkAway.zip** from the [latest release](https://github.com/mrinesh/WalkAway/releases/latest).
2. Double-click the zip, then drag **WalkAway** into your **Applications** folder.
3. Open WalkAway. macOS says it *"could not verify"* the app. Click **Done**. (This happens once; see [why](#why-does-macos-warn-about-the-app).)
4. Open **System Settings → Privacy & Security**, scroll to the bottom, and click **Open Anyway** next to WalkAway. Enter your password if asked.

WalkAway opens, and from then on it opens normally.

### Getting started

- Click the **walking figure** in the menu bar to see the time until your next break and change settings.
- To start WalkAway automatically, turn on **Launch at login**. macOS shows a *"Login Item Added"* notification. That's expected.
- To quit, open the popover and click **Quit** (or press **⌘Q** while it's open).

### Updating

Click **Check for Updates** at the bottom of the popover. If there's a new version, click **Update**: WalkAway installs it and restarts itself. (You can also run the install line again.)

### Uninstall

1. Turn off **Launch at login** in the popover, then click **Quit**.
2. Drag **WalkAway** from Applications to the Trash.
3. Optional: to remove your saved settings too, run `defaults delete io.github.mrinesh.WalkAway` in Terminal.

## Permissions

**WalkAway doesn't ask for any permissions.** There are no pop-ups for accessibility, screen recording, microphone, camera, notifications, or files, because it doesn't need any of them:

| WalkAway needs to know… | How it finds out | Permission |
| --- | --- | --- |
| Whether you're at your Mac | Seconds since your last key press or mouse move (not *which* keys) | None |
| Whether you're in a meeting | Which meeting apps are running and whether a call is in progress | None |
| Whether you're on a call in a browser or other app | Whether an app is using the microphone, the same thing the orange menu bar dot shows. WalkAway never listens | None |
| Whether a video is playing | Whether any app is keeping the display awake | None |
| Whether the screen is locked or asleep | Standard macOS screen-lock and sleep events | None |
| How to pause your video for a break | A Pause command sent through macOS's media controls | None |

The only system message you'll ever see is the *"Login Item Added"* notification, and only if you turn on Launch at login.

## Settings

<img src="docs/images/popover.png" alt="The WalkAway menu bar popover: a countdown ring, Pause button, and settings" width="320" align="right"/>

Click the walking-figure icon in the menu bar. The top of the popover shows a countdown ring, what's coming next, and a Pause/Resume button. Settings are below it, and the version and **Check for Updates** are at the bottom.

| Setting | Default | Options |
| --- | --- | --- |
| Break every | 30 min | 30–120 min |
| Short break | 30 sec | 30–180 sec |
| Long break (every 3rd break) | 5 min | 5–30 min |
| Hold breaks during meetings | On | On / Off |
| Reset when away for | 10 min | 5–60 min |
| Launch at login | Off | On / Off |

<br clear="right"/>

## How a break cycle works

```mermaid
flowchart LR
    A[Working] -->|frequency − 30 s| B[Heads-up toast]
    B -->|30 s| C[Break overlay<br/>media paused]
    C -->|countdown ends<br/>or Skip| D[Chime]
    D --> A
    A -.->|break due<br/>during a call| M[Break held]
    M -.->|call ends| G[2-minute heads-up]
    G --> C
    A -.->|idle past threshold, or<br/>screen off ≥ 10 s| W[Away<br/>timer reset]
    W -.->|any input| A
```

The countdown only runs while you're actually at your Mac:

| Situation | Countdown |
| --- | --- |
| You're typing or using the mouse | Runs |
| A video is playing, even without input | Runs |
| No input for 60 seconds | Frozen |
| No input past your inactivity threshold | Reset to the full interval, shown as **Away** until you're back |
| Screen saver, lock, display or Mac sleep for 10 s or more | Reset, shown as **Away** |
| You're in a meeting | Runs, even without input. If it reaches zero, the break waits until the call ends, then starts 2 minutes later |

## Privacy

- **Nothing leaves your Mac.** No analytics, no accounts, no tracking.
- WalkAway only goes online when **you** click *Check for Updates* (it asks GitHub for the latest version number) or *Update* (it downloads the new version from GitHub). It never checks in the background.
- Settings are stored locally in `UserDefaults` (`io.github.mrinesh.WalkAway`).
- Meeting detection only looks at which apps are running, at macOS power assertions (the same list `pmset -g assertions` shows), and at *whether* an app is using the microphone. It never records or listens, and never accesses your camera or meeting content.

## Under the hood

| File | Responsibility |
| --- | --- |
| [`WalkAwayApp.swift`](WalkAway/WalkAwayApp.swift) | App entry point and `AppDelegate`: break timers, pause/resume, meeting detection, inactivity tracking, sleep/wake, Launch at Login, the settings popover, and the heads-up toast. |
| [`BreakScheduler.swift`](WalkAway/BreakScheduler.swift) | The work-timer state machine (working, on break, away). It holds no timers and reads no system state, so it's fully unit tested. |
| [`SystemActivity.swift`](WalkAway/SystemActivity.swift) | Reads system idle time, power assertions (video playing, Teams calls), and which apps are using the microphone. |
| [`UpdateChecker.swift`](WalkAway/UpdateChecker.swift) | *Check for Updates*: asks GitHub for the newest release and runs the installer. |
| [`OverlayWindowController.swift`](WalkAway/OverlayWindowController.swift) | The full-screen break window, one per display, with its animated background and Skip button. |
| [`MediaController.swift`](WalkAway/MediaController.swift) | Pauses system-wide “Now Playing” media when a break starts. |
| [`welcome.mp3`](WalkAway/welcome.mp3) | The end-of-break chime. |
| [`install.sh`](install.sh) | The one-line installer: downloads the latest release into Applications. |
| [`scripts/build-release.sh`](scripts/build-release.sh) | Builds a universal Release and zips it for a GitHub release. |

### Idle and screen-off detection
Once a second, WalkAway asks macOS how long it has been since the last keyboard, mouse or trackpad input (`CGEventSource.secondsSinceLastEventType`). This covers the whole system and needs no permissions. To tell whether a video is playing, it checks whether any app is keeping the display awake (`PreventUserIdleDisplaySleep`), which video players do and music players don't.

Screen-off is tracked as a set of reasons: screen saver, lock screen, display sleep, system sleep and switching users. The screen only counts as back once every reason has cleared, so a screen saver that turns into a lock screen is measured as one stretch. Durations use the wall clock, so time spent asleep counts.

### Meeting detection
Every 2 seconds, while the option is on, WalkAway checks for a call in this order:

| App | Signal |
| --- | --- |
| Zoom | The in-meeting helper process (`CptHost`) is running |
| Webex | The meeting host process (`washost`) is running |
| Teams | The *Microsoft Teams Call in progress* power assertion is held. New Teams creates it when a call starts (muted or not) and releases it on hang-up |
| Anything else: browsers, Slack, Discord, FaceTime, … | An app is recording from the microphone (Core Audio's per-process `IsRunningInput`). macOS's own background services such as Siri are ignored. Web calls keep the mic open while you're muted, so a muted call still counts |

### Pausing media
macOS has no public API to control another app's playback. Since macOS 15.4, the private `MediaRemote` framework also refuses requests from third-party apps. WalkAway gets around this by running a short script with Apple's own `/usr/bin/perl`, which macOS still allows to use `MediaRemote`. The script checks whether anything is playing and, if it is, sends an explicit **Pause** command. It never sends a play/pause toggle, so it can't accidentally resume something. If the script fails, WalkAway sends the Pause command directly as a fallback.

This approach needs the app to run **outside the App Sandbox**, which is why WalkAway isn't distributed through the Mac App Store.

### Testing tip
Waiting 30 minutes for a break gets old. In `WalkAwayApp.swift`, set:
```swift
private let testingBreakFrequencyMinutes: Int? = 1
```
to get a break every minute. Set it back to `nil` before committing.

To run the unit tests:
```bash
xcodebuild test -project WalkAway.xcodeproj -scheme WalkAway -only-testing:WalkAwayTests
```

## Why does macOS warn about the app?

Apple only lets an app open without warnings if the developer pays for an Apple Developer account and submits each build to Apple for a malware scan ("notarization"). WalkAway is a free side project and isn't notarized, so macOS can't vouch for it and asks you to confirm once.

The one-line installer skips the warning because files downloaded from Terminal aren't flagged the way browser downloads are. Either way, the app is identical: it's built from the code in this repo, and you can [build it yourself](#build-from-source) if you prefer.

## Build from source

You need **Xcode 26** or later (the project uses the macOS 26 SDK and an Icon Composer icon). The app itself still runs on macOS 15.2+. No Apple Developer account is required: the project is set to *Sign to Run Locally*.

```bash
git clone https://github.com/mrinesh/WalkAway.git
cd WalkAway
open WalkAway.xcodeproj
```

Press **⌘R** to run. To build a universal Release and install it:

```bash
scripts/build-release.sh
ditto build/Build/Products/Release/WalkAway.app /Applications/WalkAway.app
open /Applications/WalkAway.app
```

## Known limitations

- **Media pausing relies on private macOS behavior** and could break in a future macOS update.
- Only the app macOS considers “Now Playing” is paused, which is usually the one you used most recently.
- Teams detection supports the new Teams app (2023 and later). Classic Teams is retired and isn't detected.
- Anything that keeps the display awake counts as watching video, so the away reset won't trigger while it runs. That includes Amphetamine, `caffeinate -d`, Keynote and Zoom calls.
- Any app recording from the microphone counts as a call, so breaks also wait while, say, a voice-memo or dictation app is recording.

## Contributing

Issues and pull requests are welcome. If you're adding support for a new meeting app, implement the `MeetingDetector` protocol in `WalkAwayApp.swift` and register it in `MeetingMonitor`.

### Publishing a release

`install.sh` and *Check for Updates* always use `WalkAway.zip` from the newest GitHub release, so keep that file name. To publish one, bump **Version** in Xcode (target → General), then tag it to match:

```bash
scripts/build-release.sh
gh release create v1.2.0 build/WalkAway.zip --title "WalkAway 1.2.0" --generate-notes
```

## Acknowledgements

The Perl-based `MediaRemote` workaround is inspired by [ungive/mediaremote-adapter](https://github.com/ungive/mediaremote-adapter).

## License

WalkAway is released under the [MIT License](LICENSE).
