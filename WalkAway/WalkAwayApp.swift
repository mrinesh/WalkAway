//
//  WalkAwayApp.swift
//  WalkAway
//
//  Created by rinesh on 04/04/25.
//

import SwiftUI
import AppKit
import Combine
import ServiceManagement // Import for Launch at Login
import AVFoundation
import CoreAudio
import AVKit // Add AVKit for capture device access
#if canImport(Darwin)
import Darwin
#endif

@main
struct WalkAwayApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            // We need a real view here for the Settings window to work correctly.
            // SettingsView is shown in the popover, not here.
            SettingsPlaceholderView()
        }
    }
}

// Simple placeholder view for the main settings window (if needed)
struct SettingsPlaceholderView: View {
    var body: some View {
        Text("Configure WalkAway settings via the menu bar icon.")
            .padding()
    }
}

class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    // Main app components
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    var overlayWindowControllers: [OverlayWindowController] = []
    var notificationWindowController: NotificationWindowController? // Controller for the notification popup
    private var tickTimer: Timer? // Drives the work timer once per second
    private var breakCountdownTimer: Timer? // Counts down the break overlay
    private var meetingCheckTimer: Timer? // Added: Timer to check for active meetings
    
    // Settings (persisted with UserDefaults)
    @AppStorage("breakFrequencyMinutes") var breakFrequencyMinutes: Int = 30
    @AppStorage("shortBreakDurationSeconds") var shortBreakDurationSeconds: Int = 30
    @AppStorage("longBreakDurationSeconds") var longBreakDurationSeconds: Int = 300 // Changed to 5 minutes (300 seconds)
    @AppStorage("breakCycleCount") var breakCycleCount: Int = 0
    @AppStorage("launchAtLoginEnabled") var launchAtLoginEnabled: Bool = false // Added for launch setting
    @AppStorage("pauseForMeetingAppsEnabled") var pauseForMeetingAppsEnabled: Bool = true
    @AppStorage("inactivityThresholdMinutes") var inactivityThresholdMinutes: Int = 10 // New setting
    
    // TEMP testing override: set to nil to use the user's configured frequency
    private let testingBreakFrequencyMinutes: Int? = nil
    private var effectiveBreakFrequencyMinutes: Int { testingBreakFrequencyMinutes ?? breakFrequencyMinutes }
    
    // Constants
    let preBreakWarningDuration: TimeInterval = 30.0 // Duration of the warning popup
    let targetMeetingAppBundleIDs: Set<String> = [
        "us.zoom.xos",             // Zoom
        "com.microsoft.teams",     // Microsoft Teams
        "com.webex.meetingmanager",// Webex Meetings App (may vary)
        "Cisco-Systems.Spark",    // Webex App (newer)
        "com.skype.skype",         // Skype
        // Browser-based are harder - might need to add Safari/Chrome/Edge if GMeet detection is critical, but it's less precise
        // "com.apple.Safari",
        // "com.google.Chrome",
        // "com.microsoft.edgemac"
    ]
    // Add missing declaration for ownBundleID
    let ownBundleID = Bundle.main.bundleIdentifier ?? "com.example.WalkAway" // Get own ID, provide fallback
    
    // Current state
    var isBreakActive = false
    var remainingSeconds = 0 // Remaining seconds *during* a break
    var isInMeeting = false // A meeting app is in a call (and meeting detection is on)
    
    // Motivational messages
    let motivationalMessages = [
        "Stand up, stretch, take a walk. Your body will thank you and so will your mind!",
        "Hydrate! A quick glass of water will go a long way :)",
        "Look out the window, focus on something distant. Rest your eyes.",
        "Deep breaths. Relax your shoulders. Take a short walk around the room",
        "Time for a quick break! Step away and recharge."
    ]
    var currentMessage = ""
    
    // Pause state tracking
    var isPaused: Bool = false
    var timerStartTime: Date? // Start time of the current timer phase (main or final countdown)
    var remainingTimeUntilBreak: TimeInterval = 0 // Total time remaining until break starts (used when paused)
    var remainingPreBreakTime: TimeInterval = 0 // Time remaining in pre-break warning (used when paused)
    
    // Add a published property to update the UI with time remaining
    @objc dynamic var timeUntilBreakFormatted: String = "--:--"
    
    // Work timer state (see BreakScheduler)
    private lazy var scheduler = BreakScheduler(configuration: currentSchedulerConfiguration())
    private var lastTickUptime = ProcessInfo.processInfo.systemUptime
    
    private enum ScreenOffReason {
        case screenSaver, screenLocked, displaysAsleep, systemAsleep, sessionInactive
    }
    // Saver and lock often overlap, so the screen only counts as back once every reason has cleared
    private var screenOffReasons: Set<ScreenOffReason> = []
    
    private func currentSchedulerConfiguration() -> BreakScheduler.Configuration {
        BreakScheduler.Configuration(
            workInterval: TimeInterval(effectiveBreakFrequencyMinutes * 60),
            awayThreshold: TimeInterval(inactivityThresholdMinutes * 60),
            warningLead: preBreakWarningDuration
        )
    }
    
    // MARK: - Meeting Detection Protocol and Types
    protocol MeetingDetector {
        func isInMeeting() -> Bool
        var name: String { get }
    }

    // MARK: - Zoom Meeting Detector
    class ZoomMeetingDetector: MeetingDetector {
        var name: String { "Zoom" }
        
        func isInMeeting() -> Bool {
            ProcessInfo.processInfo.processIdentifier != 0 &&
                NSRunningApplication.runningApplications(withBundleIdentifier: "us.zoom.CptHost").count > 0
        }
    }

    // MARK: - Webex Meeting Detector
    class WebexMeetingDetector: MeetingDetector {
        var name: String { "Webex" }
        
        func isInMeeting() -> Bool {
            NSWorkspace.shared.runningApplications.contains { app in
                if let executableName = app.executableURL?.lastPathComponent {
                    return executableName.lowercased() == "washost"
                }
                return false
            }
        }
    }

    // MARK: - Teams Meeting Detector
    /// New Teams (com.microsoft.teams2) holds a power assertion with this name for exactly the length of a call,
    /// muted or not, and releases it on hang-up. Reading assertions needs no permissions.
    class TeamsMeetingDetector: MeetingDetector {
        var name: String { "Teams" }
        private static let callAssertionName = "Microsoft Teams Call in progress"

        func isInMeeting() -> Bool {
            SystemActivity.hasPowerAssertion(named: Self.callAssertionName)
        }
    }

    // MARK: - Meeting Monitor
    class MeetingMonitor {
        private let detectors: [MeetingDetector]
        
        init() {
            self.detectors = [
                ZoomMeetingDetector(),
                WebexMeetingDetector(),
                TeamsMeetingDetector()
            ]
        }
        
        func checkForActiveMeetings() -> (isActive: Bool, activeMeetingApp: String?) {
            for detector in detectors {
                if detector.isInMeeting() {
                    return (true, detector.name)
                }
            }
            return (false, nil)
        }
    }

    // Add MeetingMonitor property to AppDelegate
    private var meetingMonitor: MeetingMonitor!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Use self.ownBundleID to resolve scope
        print("App launched. Own bundle ID: \(self.ownBundleID)") 
        
        // Set up status item in menu bar
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "figure.walk", accessibilityDescription: "WalkAway")
            // Restore direct action to open popover on click
            button.action = #selector(togglePopover)
            button.target = self 
        }
        
        // Set up popover with SwiftUI content
        popover = NSPopover()
        popover?.behavior = .transient
        
        let settingsView = SettingsView(
            frequencyMinutes: $breakFrequencyMinutes,
            shortBreakDurationSeconds: $shortBreakDurationSeconds,
            longBreakDurationSeconds: $longBreakDurationSeconds,
            launchAtLoginEnabled: $launchAtLoginEnabled,
            pauseForMeetingAppsEnabled: $pauseForMeetingAppsEnabled,
            inactivityThresholdMinutes: $inactivityThresholdMinutes,
            status: { [weak self] in self?.timerStatus() ?? .placeholder },
            onSettingsChanged: { [weak self] in
                self?.restartBreakTimer()
            },
            onPauseResumeToggled: { [weak self] in
                self?.togglePauseResume()
            },
            onLaunchSettingChanged: { [weak self] in
                self?.toggleLaunchAtLogin()
            }
        )
        
        // Wrap the SwiftUI view in a hosting controller
        let hostingController = NSHostingController(rootView: settingsView)
        hostingController.sizingOptions = [.preferredContentSize]
        popover?.contentViewController = hostingController
        
        // Sync launch at login status on startup
        syncLaunchAtLoginState()
        
        setupScreenStateObservers()
        
        meetingMonitor = MeetingMonitor()
        startMeetingCheckTimer()
        
        startTickTimer()
    }
    
    @objc func togglePopover() {
        if let popover = popover, let button = statusItem?.button {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                popover.contentViewController?.view.window?.makeKey()
                
                // Add this line to ensure the time display is updated immediately when opening the popover
                updateTimeDisplay()
            }
        }
    }
    
    // MARK: - Work Timer

    private func startTickTimer() {
        lastTickUptime = ProcessInfo.processInfo.systemUptime
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        tickTimer = timer
        updateTimeDisplay()
    }

    private func tick() {
        let uptime = ProcessInfo.processInfo.systemUptime
        let elapsed = uptime - lastTickUptime
        lastTickUptime = uptime

        // Re-read settings every tick so slider changes apply immediately
        scheduler.configuration = currentSchedulerConfiguration()
        let inputs = BreakScheduler.Inputs(
            idleSeconds: SystemActivity.secondsSinceLastInput(),
            isVideoPlaying: SystemActivity.isDisplaySleepPrevented(),
            isInMeeting: isInMeeting,
            isManuallyPaused: isPaused
        )
        handle(scheduler.tick(elapsed: elapsed, now: Date().timeIntervalSinceReferenceDate, inputs: inputs))
        updateTimeDisplay()
    }

    private func handle(_ events: [BreakScheduler.Event]) {
        for event in events {
            switch event {
            case .warning:
                showCustomNotification()
            case .breakDue:
                triggerBreak()
            case .wentAway:
                print("[Activity] User is away. Break cycle reset.")
                breakCycleCount = 0
                notificationWindowController?.closeNotificationImmediately()
                notificationWindowController = nil
                if isBreakActive {
                    closeBreakOverlay()
                }
            case .returned:
                print("[Activity] User is back. Timer resumed.")
            case .breakAfterMeeting:
                print("[Meeting Check] Meeting ended with a break due. Break in \(Int(scheduler.configuration.postMeetingGrace))s.")
                showPauseNotification(message: "Meeting over. Your break starts in 2 minutes.")
            }
        }
    }

    func restartBreakTimer() {
        guard !isBreakActive else { return }
        print("Restarting timer with new settings")
        scheduler.configuration = currentSchedulerConfiguration()
        scheduler.resetCycle()
        updateTimeDisplay()
    }

    func showCustomNotification() {
        notificationWindowController?.closeNotificationImmediately()
        let secondsLeft = Int(scheduler.remaining.rounded(.up))
        notificationWindowController = NotificationWindowController(message: "Break starting in \(secondsLeft)s...")
        notificationWindowController?.showNotification()
    }

    // MARK: - Break Overlay

    func triggerBreak() {
        guard !isBreakActive else { return }

        notificationWindowController?.closeNotificationImmediately()
        notificationWindowController = nil
        isBreakActive = true

        // Pause any playing media so it doesn't keep running in the background during the break
        MediaController.shared.pauseIfPlaying()

        // Every 3rd break is a long, non-skippable one
        breakCycleCount += 1
        let isLongBreak = (breakCycleCount % 3 == 0)
        remainingSeconds = isLongBreak ? longBreakDurationSeconds : shortBreakDurationSeconds
        print("Triggering \(isLongBreak ? "LONG (non-skippable)" : "SHORT (skippable)") break (\(remainingSeconds)s)")
        if breakCycleCount >= 99 { breakCycleCount = 0 }

        currentMessage = motivationalMessages.randomElement() ?? "Take a break!"

        overlayWindowControllers.forEach { $0.close() }
        overlayWindowControllers = []
        for screen in NSScreen.screens {
            let overlayController = OverlayWindowController(screen: screen, isSkippable: !isLongBreak)
            overlayController.currentMessage = currentMessage
            overlayController.skipCallback = { [weak self] in
                self?.finishBreak(skipped: true)
            }
            overlayController.showWindow(nil)
            overlayWindowControllers.append(overlayController)
        }

        startCountdownTimer()
    }

    func startCountdownTimer() {
        breakCountdownTimer?.invalidate()
        let countdownTimer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }

            self.remainingSeconds -= 1
            let formattedTime = self.formatTime(seconds: self.remainingSeconds)
            for overlayController in self.overlayWindowControllers {
                overlayController.updateTimeDisplay(formattedTime)
            }

            if self.remainingSeconds <= 0 {
                self.finishBreak(skipped: false)
            }
        }
        RunLoop.main.add(countdownTimer, forMode: .common)
        breakCountdownTimer = countdownTimer
    }

    func finishBreak(skipped: Bool) {
        closeBreakOverlay()

        if let soundURL = Bundle.main.url(forResource: "welcome", withExtension: "mp3") {
            NSSound(contentsOf: soundURL, byReference: false)?.play()
        } else {
            print("Warning: Custom sound file 'welcome.mp3' not found in bundle. Playing fallback.")
            NSSound(named: "Bottle")?.play()
        }

        scheduler.finishBreak()
        updateTimeDisplay()
    }

    private func closeBreakOverlay() {
        breakCountdownTimer?.invalidate()
        breakCountdownTimer = nil
        isBreakActive = false
        notificationWindowController?.closeNotificationImmediately()
        notificationWindowController = nil
        overlayWindowControllers.forEach { $0.close() }
        overlayWindowControllers = []
    }

    func formatTime(seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }

    func updateTimeDisplay() {
        if isBreakActive { return }
        if scheduler.phase == .away && !isPaused {
            timeUntilBreakFormatted = "Away"
        } else {
            timeUntilBreakFormatted = formatTime(seconds: Int(scheduler.remaining.rounded(.up)))
        }
    }

    func timerStatus() -> TimerStatus {
        let state: TimerStatus.State
        if isPaused {
            state = .paused
        } else if isInMeeting && scheduler.phase == .working {
            state = .inMeeting
        } else if scheduler.phase == .away {
            state = .away
        } else {
            state = .running
        }
        let nextIsLong = (breakCycleCount + 1) % 3 == 0
        return TimerStatus(
            state: state,
            remaining: scheduler.remaining,
            total: scheduler.configuration.workInterval,
            nextBreakIsLong: nextIsLong,
            nextBreakSeconds: nextIsLong ? longBreakDurationSeconds : shortBreakDurationSeconds
        )
    }

    // MARK: - Pause / Resume

    func pauseTimer() {
        guard !isPaused && !isBreakActive else { return }
        isPaused = true
        updateTimeDisplay()
    }

    func resumeTimer() {
        guard isPaused && !isBreakActive else { return }
        isPaused = false
        updateTimeDisplay()
    }

    func togglePauseResume() {
        if isPaused {
            resumeTimer()
        } else {
            pauseTimer()
        }
        self.objectWillChange.send()
    }

    func showPauseNotification(message: String) {
        notificationWindowController?.closeNotificationImmediately()
        notificationWindowController = NotificationWindowController(message: message)
        notificationWindowController?.showNotification()
    }

    // MARK: - Screen State (saver, lock, display sleep, system sleep, user switching)

    private var screenObservers: [(center: NotificationCenter, token: NSObjectProtocol)] = []

    private func setupScreenStateObservers() {
        let distributed = DistributedNotificationCenter.default()
        let workspace = NSWorkspace.shared.notificationCenter
        let observations: [(NotificationCenter, Notification.Name, ScreenOffReason, Bool)] = [
            (distributed, Notification.Name("com.apple.screensaver.didstart"), .screenSaver, true),
            (distributed, Notification.Name("com.apple.screensaver.didstop"), .screenSaver, false),
            (distributed, Notification.Name("com.apple.screenIsLocked"), .screenLocked, true),
            (distributed, Notification.Name("com.apple.screenIsUnlocked"), .screenLocked, false),
            (workspace, NSWorkspace.screensDidSleepNotification, .displaysAsleep, true),
            (workspace, NSWorkspace.screensDidWakeNotification, .displaysAsleep, false),
            (workspace, NSWorkspace.willSleepNotification, .systemAsleep, true),
            (workspace, NSWorkspace.didWakeNotification, .systemAsleep, false),
            (workspace, NSWorkspace.sessionDidResignActiveNotification, .sessionInactive, true),
            (workspace, NSWorkspace.sessionDidBecomeActiveNotification, .sessionInactive, false),
        ]
        for (center, name, reason, isOff) in observations {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.setScreenOff(isOff, reason: reason)
            }
            screenObservers.append((center, token))
        }
    }

    private func setScreenOff(_ isOff: Bool, reason: ScreenOffReason) {
        let now = Date().timeIntervalSinceReferenceDate
        let wasOff = !screenOffReasons.isEmpty
        if isOff {
            screenOffReasons.insert(reason)
        } else {
            screenOffReasons.remove(reason)
        }
        let isNowOff = !screenOffReasons.isEmpty

        if isNowOff && !wasOff {
            print("[Screen] Off (\(reason))")
            scheduler.screenDidTurnOff(at: now)
        } else if !isNowOff && wasOff {
            print("[Screen] On")
            handle(scheduler.screenDidTurnOn(at: now))
        }
        updateTimeDisplay()
    }

    // MARK: - Launch at Login
    func syncLaunchAtLoginState() {
        // Ensure the system state matches the stored preference on launch
        toggleLaunchAtLogin()
    }
    
    func toggleLaunchAtLogin() {
        let status = SMAppService.mainApp.status
        print("Setting Launch at Login to: \(launchAtLoginEnabled) (current status: \(status.rawValue))")
        do {
            if launchAtLoginEnabled {
                // .notFound happens when the login item was removed or went stale; registering again fixes it.
                // .requiresApproval means the user switched it off in System Settings, so leave that alone.
                if status == .notRegistered || status == .notFound {
                    try SMAppService.mainApp.register()
                    print("Successfully registered app for launch at login.")
                }
            } else {
                if status == .enabled || status == .requiresApproval {
                    try SMAppService.mainApp.unregister()
                    print("Successfully unregistered app from launch at login.")
                }
            }
        } catch {
            print("Failed to update Launch at Login setting: \(error.localizedDescription)")
            // Optionally revert the toggle state if setting failed
            // launchAtLoginEnabled.toggle()
        }
    }
    
    // MARK: - Cleanup
    deinit {
        screenObservers.forEach { $0.center.removeObserver($0.token) }
        tickTimer?.invalidate()
        breakCountdownTimer?.invalidate()
        meetingCheckTimer?.invalidate()
    }

    func startMeetingCheckTimer() {
        meetingCheckTimer?.invalidate()
        meetingCheckTimer = Timer(timeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.checkForActiveMeetings()
        }
        if let timer = meetingCheckTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    /// Only records whether a call is in progress; BreakScheduler decides what that means
    /// (the countdown keeps running, and a break that comes due waits until the call ends).
    /// Turning the setting off counts as the meeting ending.
    func checkForActiveMeetings() {
        let meetingStatus = pauseForMeetingAppsEnabled ? meetingMonitor.checkForActiveMeetings() : (isActive: false, activeMeetingApp: nil)
        guard meetingStatus.isActive != isInMeeting else { return }
        isInMeeting = meetingStatus.isActive
        if isInMeeting {
            print("[Meeting Check] \(meetingStatus.activeMeetingApp ?? "Unknown") meeting started. Breaks will wait until it ends.")
            // Don't let a heads-up toast sit on screen during the call
            notificationWindowController?.closeNotificationImmediately()
            notificationWindowController = nil
        } else {
            print("[Meeting Check] Meeting ended.")
        }
    }
}

// MARK: - Notification Window Components (Added Here)

class NotificationWindowController: NSWindowController, NSWindowDelegate {

    private var autoCloseTimer: Timer?
    private let displayDuration: TimeInterval = 5.0 // How long the notification stays visible

    // Convenience initializer
    convenience init(message: String) {
        // Create a small, borderless window
        let windowSize = NSSize(width: 280, height: 60)
        // Position calculation will happen in showNotification
        let initialRect = NSRect(origin: .zero, size: windowSize) 

        let window = NSWindow(
            contentRect: initialRect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        // Configure window properties
        window.level = .floating // Keep it above most other windows
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        window.isMovableByWindowBackground = false
        window.ignoresMouseEvents = true // Notification is not interactive
        window.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle] // Behaves like a temporary panel

        // Use SwiftUI for the content view
        let notificationView = NotificationView(message: message)
        let hostingController = NSHostingController(rootView: notificationView)
        hostingController.view.frame.size = windowSize
        window.contentViewController = hostingController

        self.init(window: window)
        window.delegate = self // Set delegate for potential future use
    }

    // Show the notification window positioned and start auto-close timer
    func showNotification() {
        guard let window = self.window else { return }
        
        // Calculate position (e.g., top-right corner of main screen)
        if let mainScreen = NSScreen.main {
            let screenRect = mainScreen.visibleFrame // Use visibleFrame to avoid menu/dock
            let padding: CGFloat = 20
            let windowSize = window.frame.size
            let originX = screenRect.maxX - windowSize.width - padding
            let originY = screenRect.maxY - windowSize.height - padding
            window.setFrameOrigin(NSPoint(x: originX, y: originY))
        }

        // Fade in animation
        window.alphaValue = 0
        window.orderFrontRegardless() // Show without activating app
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.3
            window.animator().alphaValue = 1.0
        })

        // Start timer to auto-close
        autoCloseTimer?.invalidate() // Invalidate previous timer if any
        autoCloseTimer = Timer.scheduledTimer(
            timeInterval: displayDuration,
            target: self,
            selector: #selector(closeNotificationAnimated),
            userInfo: nil,
            repeats: false
        )
        // Ensure timer runs even if UI is busy
        if let timer = autoCloseTimer {
             RunLoop.main.add(timer, forMode: .common)
        }
    }

    // Close the notification window immediately
    func closeNotificationImmediately() {
        autoCloseTimer?.invalidate()
        autoCloseTimer = nil
        // Check if window exists and is visible before closing
        if self.window?.isVisible ?? false {
             self.close() // NSWindowController's close method
        }
    }
    
    // Close the notification window with fade-out animation (called by timer)
    @objc private func closeNotificationAnimated() {
         guard let window = self.window, window.isVisible else {
             closeNotificationImmediately() // Close immediately if not visible or no window
             return
         }

        autoCloseTimer?.invalidate()
        autoCloseTimer = nil
        
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.4
            window.animator().alphaValue = 0
        }, completionHandler: {
            self.close() // Call NSWindowController's close
        })
    }

    // Ensure timer is invalidated if the window controller is deallocated
    deinit {
        print("NotificationWindowController deinit")
        autoCloseTimer?.invalidate()
    }
}

// Simple SwiftUI view for the notification content
struct NotificationView: View {
    let message: String

    var body: some View {
        ZStack {
             // Background with blur effect
             VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                 .cornerRadius(10) // Rounded corners

             // Message Text
             Text(message)
                 .font(.system(size: 14, weight: .medium))
                 .foregroundColor(.primary.opacity(0.9))
                 .padding(.horizontal, 15)
                 .padding(.vertical, 10)
                 .multilineTextAlignment(.center)
         }
         .frame(maxWidth: .infinity, maxHeight: .infinity)
         .edgesIgnoringSafeArea(.all) // Allow background to fill corners
    }
}

// Helper view for NSVisualEffectView in SwiftUI
struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

