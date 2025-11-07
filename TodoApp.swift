//
//  TodoApp.swift
//  TodoApp
//
//  Main app entry point
//

import SwiftUI
import AppKit

@main
struct TodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var databaseManager = DatabaseManager.shared
    
    init() {
        // Initialize database on first launch
        DatabaseManager.shared.initialize()
    }
    
    var body: some Scene {
        WindowGroup {
            TodoListView()
                .environmentObject(databaseManager)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 300, height: 400)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
        
        Settings {
            SettingsView(isPresented: .constant(true))
        }
    }
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {
    var shortcutManager = KeyboardShortcutManager.shared
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        Logger.shared.info("TodoApp launched")
        
        // Validate API key if it exists
        validateAPIKeyOnLaunch()
        
        // Set up global keyboard shortcut with press and release handlers
        shortcutManager.setupGlobalShortcut(
            onPress: {
                // Start recording when Cmd+Shift+T is pressed
                NotificationCenter.default.post(name: .startRecording, object: nil)
                self.bringAppToFront()
            },
            onRelease: {
                // Stop recording when keys are released
                NotificationCenter.default.post(name: .stopRecording, object: nil)
            }
        )

        // Request accessibility permissions for global shortcuts
        checkAccessibilityPermissions()
        
        // Check for shortcut conflicts
        checkShortcutConflicts()
        
        // Setup cleanup on termination
        setupTerminationHandling()

        // Configure window to float above other windows
        DispatchQueue.main.async {
            if let window = NSApplication.shared.windows.first {
                window.level = .floating
                window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                window.title = "TodoApp"
                Logger.shared.debug("Window configured as floating")
            }
        }
    }

    private func validateAPIKeyOnLaunch() {
        guard OpenAIService.shared.hasAPIKey() else {
            Logger.shared.info("No API key found on launch")
            return
        }

        Task {
            // Add delay to not block app launch
            try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            let isValid = await OpenAIService.shared.validateAPIKey(OpenAIService.shared.getAPIKey() ?? "")
            if !isValid {
                Logger.shared.warning("API key validation failed on launch")
                // Post notification to show warning in UI
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .apiKeyInvalid, object: nil)
                }
            } else {
                Logger.shared.info("API key validated successfully on launch")
            }
        }
    }
    
    private func checkShortcutConflicts() {
        // Note: macOS doesn't provide a direct way to check if a shortcut is registered
        // We can only detect conflicts when we try to register and it fails
        // For now, we'll log a warning if accessibility isn't enabled
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false]
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        if !accessEnabled {
            Logger.shared.warning("Accessibility not enabled - shortcut may not work")
        }
    }
    
    private func setupTerminationHandling() {
        // Cleanup temp files on termination
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.cleanupTempFiles()
        }
    }
    
    private func cleanupTempFiles() {
        Logger.shared.info("Cleaning up temp files on termination")
        let tempDir = FileManager.default.temporaryDirectory
        
        do {
            let files = try FileManager.default.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)
            for file in files {
                // Only delete our audio files (m4a extension)
                if file.pathExtension == "m4a" {
                    try? FileManager.default.removeItem(at: file)
                }
            }
            Logger.shared.info("Temp files cleaned up")
        } catch {
            Logger.shared.error("Failed to cleanup temp files: \(error.localizedDescription)")
        }
    }
    
    private func bringAppToFront() {
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApplication.shared.windows.first {
            window.makeKeyAndOrderFront(nil)
        }
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        shortcutManager.removeGlobalShortcut()
    }

    private func checkAccessibilityPermissions() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        if !accessEnabled {
            print("⚠️ Accessibility permissions needed for global shortcuts")
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let showVoiceRecorder = Notification.Name("showVoiceRecorder")
    static let startRecording = Notification.Name("startRecording")
    static let stopRecording = Notification.Name("stopRecording")
    static let apiKeyInvalid = Notification.Name("apiKeyInvalid")
}

