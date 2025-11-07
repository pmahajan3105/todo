//
//  Logger.swift
//  TodoApp
//
//  Centralized logging utility
//

import Foundation
import OSLog

class Logger {
    static let shared = Logger()
    
    private let fileLogger: FileLogger
    private let osLogger: OSLog
    
    private init() {
        self.fileLogger = FileLogger()
        self.osLogger = OSLog(subsystem: "com.todoapp", category: "TodoApp")
    }
    
    func log(_ message: String, level: LogLevel = .info) {
        let timestamp = DateFormatter.logFormatter.string(from: Date())
        let logMessage = "[\(timestamp)] [\(level.rawValue.uppercased())] \(message)"
        
        // Console output (always)
        print(logMessage)
        
        // OSLog for system integration
        switch level {
        case .debug:
            os_log("%{public}@", log: osLogger, type: .debug, message)
        case .info:
            os_log("%{public}@", log: osLogger, type: .info, message)
        case .warning:
            os_log("%{public}@", log: osLogger, type: .default, message)
        case .error:
            os_log("%{public}@", log: osLogger, type: .error, message)
        }
        
        // File logging
        fileLogger.write(logMessage)
    }
    
    func debug(_ message: String) {
        log(message, level: .debug)
    }
    
    func info(_ message: String) {
        log(message, level: .info)
    }
    
    func warning(_ message: String) {
        log(message, level: .warning)
    }
    
    func error(_ message: String) {
        log(message, level: .error)
    }
}

enum LogLevel: String {
    case debug = "DEBUG"
    case info = "INFO"
    case warning = "WARN"
    case error = "ERROR"
}

// MARK: - File Logger

private class FileLogger {
    private let logFileURL: URL
    private let maxLogFileSize: Int64 = 5 * 1024 * 1024 // 5MB
    private let maxLogFiles = 5
    
    init() {
        let fileManager = FileManager.default
        
        // Get app support directory with proper error handling
        let appSupportURL: URL
        do {
            appSupportURL = try fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
        } catch {
            // Fallback to temp directory if app support fails
            appSupportURL = fileManager.temporaryDirectory
            print("⚠️ Failed to get Application Support directory, using temp: \(error.localizedDescription)")
        }
        
        let logsFolder = appSupportURL
            .appendingPathComponent("TodoApp", isDirectory: true)
            .appendingPathComponent("logs", isDirectory: true)
        
        try? fileManager.createDirectory(at: logsFolder, withIntermediateDirectories: true)
        
        logFileURL = logsFolder.appendingPathComponent("app.log")
        
        // Rotate logs if needed
        rotateLogsIfNeeded()
    }
    
    func write(_ message: String) {
        guard let data = (message + "\n").data(using: .utf8) else { return }
        
        if let fileHandle = try? FileHandle(forWritingTo: logFileURL) {
            fileHandle.seekToEndOfFile()
            fileHandle.write(data)
            fileHandle.closeFile()
        } else {
            // Create file if it doesn't exist
            try? data.write(to: logFileURL)
        }
        
        // Check if rotation needed
        if let attributes = try? FileManager.default.attributesOfItem(atPath: logFileURL.path),
           let fileSize = attributes[.size] as? Int64,
           fileSize > maxLogFileSize {
            rotateLogs()
        }
    }
    
    private func rotateLogsIfNeeded() {
        let fileManager = FileManager.default
        if let attributes = try? fileManager.attributesOfItem(atPath: logFileURL.path),
           let fileSize = attributes[.size] as? Int64,
           fileSize > maxLogFileSize {
            rotateLogs()
        }
    }
    
    private func rotateLogs() {
        let fileManager = FileManager.default
        let logsFolder = logFileURL.deletingLastPathComponent()
        
        // Rotate existing logs
        for i in (1..<maxLogFiles).reversed() {
            let oldFile = logsFolder.appendingPathComponent("app.\(i).log")
            let newFile = logsFolder.appendingPathComponent("app.\(i + 1).log")
            
            if fileManager.fileExists(atPath: oldFile.path) {
                try? fileManager.moveItem(at: oldFile, to: newFile)
            }
        }
        
        // Move current log to .1
        let rotatedFile = logsFolder.appendingPathComponent("app.1.log")
        if fileManager.fileExists(atPath: logFileURL.path) {
            try? fileManager.moveItem(at: logFileURL, to: rotatedFile)
        }
    }
}

// MARK: - Date Formatter Extension

private extension DateFormatter {
    static let logFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()
}

