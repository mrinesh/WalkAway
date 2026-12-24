//
//  SystemActivity.swift
//  WalkAway
//

import Foundation
import CoreAudio
import CoreGraphics
import IOKit.pwr_mgt

enum SystemActivity {
    /// Seconds since the last keyboard, mouse, or trackpad input anywhere in the session. Needs no permissions.
    static func secondsSinceLastInput() -> TimeInterval {
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    /// True while an app keeps the display awake, which video players do during playback.
    /// Audio-only playback only blocks system sleep, so it doesn't count.
    static func isDisplaySleepPrevented() -> Bool {
        var status: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsStatus(&status) == kIOReturnSuccess,
              let assertions = status?.takeRetainedValue() as? [String: Int] else { return false }
        return (assertions["PreventUserIdleDisplaySleep"] ?? 0) > 0
    }

    /// True while any process holds a power assertion with exactly this name (as listed by `pmset -g assertions`).
    /// Needs no permissions.
    static func hasPowerAssertion(named name: String) -> Bool {
        var byProcess: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&byProcess) == kIOReturnSuccess,
              let processes = byProcess?.takeRetainedValue() as? [Int: [[String: Any]]] else { return false }
        return processes.values.contains { assertions in
            assertions.contains { $0[kIOPMAssertionNameKey] as? String == name }
        }
    }

    /// Bundle IDs of the processes currently recording from a microphone (what the orange menu bar dot shows).
    /// Reads Core Audio's process list, which needs no permissions; WalkAway never opens the mic itself.
    static func bundleIDsUsingMicrophone() -> [String] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var processes = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &processes) == noErr else { return [] }

        return processes.compactMap { process in
            isRecording(process) ? bundleID(of: process) : nil
        }
    }

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    private static func isRecording(_ process: AudioObjectID) -> Bool {
        var address = address(kAudioProcessPropertyIsRunningInput)
        var isRunningInput: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(process, &address, 0, nil, &size, &isRunningInput) == noErr && isRunningInput != 0
    }

    private static func bundleID(of process: AudioObjectID) -> String? {
        var address = address(kAudioProcessPropertyBundleID)
        var bundleID: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(process, &address, 0, nil, &size, &bundleID) == noErr else { return nil }
        // Core Audio hands back a +1 reference
        return bundleID?.takeRetainedValue() as String?
    }
}
