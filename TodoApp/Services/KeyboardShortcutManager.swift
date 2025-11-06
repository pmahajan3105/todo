//
//  KeyboardShortcutManager.swift
//  TodoApp
//
//  Global keyboard shortcut handler for voice recording
//

import Cocoa
import SwiftUI
import Combine

class KeyboardShortcutManager: ObservableObject {
    static let shared = KeyboardShortcutManager()
    
    private var keyDownMonitor: Any?
    private var keyUpMonitor: Any?
    private var flagsChangedMonitor: Any?
    private var onShortcutPressed: (() -> Void)?
    private var onShortcutReleased: (() -> Void)?
    private var isShortcutPressed = false
    @Published var hasConflict = false
    @Published var conflictMessage: String?
    
    private init() {}
    
    func setupGlobalShortcut(onPress: @escaping () -> Void, onRelease: @escaping () -> Void) {
        self.onShortcutPressed = onPress
        self.onShortcutReleased = onRelease
        
        // Check if accessibility is enabled
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false]
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        if !accessEnabled {
            hasConflict = true
            conflictMessage = "Accessibility permission required. Enable in System Settings → Privacy & Security → Accessibility"
            Logger.shared.warning("Shortcut setup failed: Accessibility not enabled")
            return
        }
        
        // Monitor key down (Cmd + Shift + T pressed)
        keyDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return }
            
            if event.modifierFlags.contains([.command, .shift]) &&
               event.charactersIgnoringModifiers?.lowercased() == "t" &&
               !self.isShortcutPressed {
                self.isShortcutPressed = true
                self.onShortcutPressed?()
            }
        }
        
        // Monitor key up (T key released)
        keyUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyUp) { [weak self] event in
            guard let self = self else { return }
            
            if event.charactersIgnoringModifiers?.lowercased() == "t" && self.isShortcutPressed {
                self.isShortcutPressed = false
                self.onShortcutReleased?()
            }
        }
        
        // Monitor flags changed (Cmd or Shift released)
        flagsChangedMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self = self else { return }
            
            // If either Cmd or Shift is released while recording
            if self.isShortcutPressed {
                let hasCommand = event.modifierFlags.contains(.command)
                let hasShift = event.modifierFlags.contains(.shift)
                
                if !hasCommand || !hasShift {
                    self.isShortcutPressed = false
                    self.onShortcutReleased?()
                }
            }
        }
    }
    
    func removeGlobalShortcut() {
        if let monitor = keyDownMonitor {
            NSEvent.removeMonitor(monitor)
            keyDownMonitor = nil
        }
        if let monitor = keyUpMonitor {
            NSEvent.removeMonitor(monitor)
            keyUpMonitor = nil
        }
        if let monitor = flagsChangedMonitor {
            NSEvent.removeMonitor(monitor)
            flagsChangedMonitor = nil
        }
        isShortcutPressed = false
    }
    
    deinit {
        removeGlobalShortcut()
    }
}

// MARK: - SwiftUI Environment

struct ShortcutManagerKey: EnvironmentKey {
    static let defaultValue = KeyboardShortcutManager.shared
}

extension EnvironmentValues {
    var shortcutManager: KeyboardShortcutManager {
        get { self[ShortcutManagerKey.self] }
        set { self[ShortcutManagerKey.self] = newValue }
    }
}

