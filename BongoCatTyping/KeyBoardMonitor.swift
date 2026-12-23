//
//  KeyBoardMonitor.swift
//  BongoCatTyping
//
//  Created by 楊皓程 on 2025/4/11.
//

import AppKit

class KeyBoardMonitor: ObservableObject {
    @Published var pressCount: Int = 0
    /// True once a listen-only event tap is active. Published so the UI can
    /// reflect whether Input Monitoring permission has actually taken effect.
    @Published var isMonitoring: Bool = false

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    init() {
        start()
    }

    /// Attempts to start monitoring. If Input Monitoring permission has not
    /// been granted yet, it asks the system to show the permission prompt and
    /// then polls until the user grants it (the grant can't take effect on an
    /// already-running tap, so we only create the tap once access is present).
    func start() {
        if CGPreflightListenEventAccess() {
            installTap()
        } else {
            // Triggers the "Input Monitoring" system prompt (once per app identity).
            CGRequestListenEventAccess()
            waitForAccessThenInstall()
        }
    }

    private func waitForAccessThenInstall() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self else { return }
            if CGPreflightListenEventAccess() {
                self.installTap()
            } else {
                self.waitForAccessThenInstall()
            }
        }
    }

    private func installTap() {
        guard eventTap == nil else { return }

        let pointerToSelf = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        let mask = (1 << CGEventType.keyDown.rawValue)

        // `.listenOnly` means we only observe events, never modify them, so this
        // requires only Input Monitoring — not the broader Accessibility access.
        if let tap = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                       place: .headInsertEventTap,
                                       options: .listenOnly,
                                       eventsOfInterest: CGEventMask(mask),
                                       callback: { _, type, event, refcon in
            if type == .keyDown, let refcon = refcon {
                let monitor = Unmanaged<KeyBoardMonitor>.fromOpaque(refcon).takeUnretainedValue()
                DispatchQueue.main.async {
                    monitor.pressCount += 1
                }
            }
            return Unmanaged.passUnretained(event)
        }, userInfo: pointerToSelf) {
            eventTap = tap
            runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
            CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            isMonitoring = true
        } else {
            isMonitoring = false
            print("Failed to create CGEventTap (make sure Input Monitoring permission is granted)")
        }
    }

    deinit {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
    }
}
