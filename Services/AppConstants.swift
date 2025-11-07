//
//  AppConstants.swift
//  TodoApp
//
//  Application-wide constants
//

import Foundation

struct AppConstants {
    // Whisper Configuration
    struct Whisper {
        static let threadCount: Int32 = 4
        static let contextReleaseDelay: TimeInterval = 120.0 // 2 minutes
        static let expectedModelSize: Int64 = 465 * 1024 * 1024 // ~465MB for small.en
        static let modelSizeTolerance: Int64 = 50 * 1024 * 1024 // ±50MB tolerance
    }
    
    // Recording Configuration
    struct Recording {
        static let minDuration: TimeInterval = 0.5 // Minimum 0.5 seconds
        static let maxDuration: TimeInterval = 60.0 // Maximum 60 seconds
        static let optimalDuration: TimeInterval = 30.0 // Whisper's optimal length
        static let sampleRate: Double = 16000.0
        static let channels: Int = 1
    }
    
    // Disk Space
    struct DiskSpace {
        static let minimumRequired: Int64 = 10 * 1024 * 1024 // 10MB minimum
    }
    
    // Task Configuration
    struct Task {
        static let maxTitleLength = 500
    }
    
    // Network
    struct Network {
        static let apiTimeout: TimeInterval = 30.0
        static let validationTimeout: TimeInterval = 10.0
    }
}

