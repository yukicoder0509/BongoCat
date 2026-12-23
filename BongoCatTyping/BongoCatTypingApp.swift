//
//  BongoCatTypingApp.swift
//  BongoCatTyping
//
//  Created by 楊皓程 on 2025/4/9.
//

import SwiftUI

@main
struct BongoCatTypingApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
            WindowGroup(id: AppDelegate.catWindowID) {
                ContentView()
            }
            .windowResizability(.contentSize)
            .windowStyle(HiddenTitleBarWindowStyle())

            Settings {
                SettingsView()
            }
        }
}

// App Delegate to configure window properties
class AppDelegate: NSObject, NSApplicationDelegate {
    static let catWindowID = "cat"

    /// Where a cat window stands, so resizing can keep its feet in place.
    private struct Placement {
        var feet: NSPoint
        var size: NSSize

        init(_ frame: NSRect) {
            feet = NSPoint(x: frame.midX, y: frame.minY)
            size = frame.size
        }
    }

    // Placement of each window already moved to its initial position
    private var placements: [ObjectIdentifier: Placement] = [:]
    private var isAdjustingPosition = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        observeCatWindow(NSWindow.didBecomeKeyNotification) { $0.configure($1) }
        observeCatWindow(NSWindow.didMoveNotification) { $0.windowDidMove($1) }
        observeCatWindow(NSWindow.didResizeNotification) { $0.windowDidResize($1) }
        observeCatWindow(NSWindow.willCloseNotification) {
            $0.placements[ObjectIdentifier($1)] = nil
        }
    }

    /// Calls the handler for cat windows only, so the Settings window keeps
    /// its normal look and position.
    private func observeCatWindow(_ name: Notification.Name,
                                  handler: @escaping (AppDelegate, NSWindow) -> Void) {
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] note in
            guard let self,
                  let window = note.object as? NSWindow,
                  window.identifier?.rawValue.hasPrefix(Self.catWindowID) == true
            else { return }
            handler(self, window)
        }
    }

    private func windowDidMove(_ window: NSWindow) {
        // Ignore moves caused by a resize; only remember where the user put it
        guard !isAdjustingPosition,
              placements[ObjectIdentifier(window)]?.size == window.frame.size
        else { return }
        placements[ObjectIdentifier(window)] = Placement(window.frame)
    }

    /// Keeps the cat's feet in place when its size changes, without letting it
    /// grow off the screen.
    private func windowDidResize(_ window: NSWindow) {
        let id = ObjectIdentifier(window)
        guard let feet = placements[id]?.feet,
              // Use the screen the cat stands on: a growing window can already
              // overlap the next screen, so `window.screen` may be the wrong one
              let vf = (NSScreen.screens.first { $0.frame.contains(feet) }
                        ?? window.screen ?? NSScreen.main)?.visibleFrame
        else { return }
        let size = window.frame.size
        placements[id]?.size = size

        let x = min(max(feet.x - size.width / 2, vf.minX), vf.maxX - size.width)
        let y = min(max(feet.y, vf.minY), vf.maxY - size.height)
        isAdjustingPosition = true
        window.setFrameOrigin(NSPoint(x: x, y: y))
        isAdjustingPosition = false
    }
    
    private func configure(_ window: NSWindow) {
        // Make window transparent
        window.backgroundColor = .clear

        // Make window stay on top
        window.level = .mainMenu + 1

        // Allow window to appear on all spaces
        window.collectionBehavior = [.canJoinAllSpaces, .stationary]

        // Hide the traffic light
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true

        // Position window (e.g., bottom right) only once, so it stays where
        // the user dragged it when the app is focused again
        if placements[ObjectIdentifier(window)] == nil, let vf = NSScreen.main?.visibleFrame {
            let x = vf.maxX - window.frame.width - 20
            let y = vf.minY + 50
            window.setFrameOrigin(NSPoint(x: x, y: y))
            placements[ObjectIdentifier(window)] = Placement(window.frame)
        }

        // Allow clicking through parts of the window (if needed)
        window.isOpaque = false
        window.hasShadow = false

        // Make the window completely transparent without shadow
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask.remove(.titled)
        window.styleMask.insert(.borderless)
    }
}
