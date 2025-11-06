//
//  WhisperService.swift
//  TodoApp
//
//  Local speech-to-text using whisper.cpp
//

import Foundation
import AVFoundation

class WhisperService {
    static let shared = WhisperService()

    private var whisperContext: OpaquePointer?
    private let modelPath: String
    private var contextReleaseWorkItem: DispatchWorkItem?
    
    private init() {
        // Model should be downloaded to ~/Library/Application Support/TodoApp/models/
        let fileManager = FileManager.default
        
        do {
            let appSupportURL = try fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            
            let modelsFolder = appSupportURL
                .appendingPathComponent("TodoApp", isDirectory: true)
                .appendingPathComponent("models", isDirectory: true)
            
            try fileManager.createDirectory(at: modelsFolder, withIntermediateDirectories: true)
            
            modelPath = modelsFolder.appendingPathComponent("ggml-small.en.bin").path
            
            Logger.shared.info("WhisperService initialized with model path: \(modelPath)")
        } catch {
            // Fallback to a default path if we can't create the directory
            let fallbackPath = NSTemporaryDirectory() + "ggml-small.en.bin"
            modelPath = fallbackPath
            Logger.shared.error("Failed to create models directory, using fallback: \(error.localizedDescription)")
        }
    }
    
    func isModelDownloaded() -> Bool {
        let exists = FileManager.default.fileExists(atPath: modelPath)
        if exists {
            // Validate model file
            return validateModelFile()
        }
        return false
    }
    
    private func validateModelFile() -> Bool {
        let fileManager = FileManager.default
        
        // Check file exists
        guard fileManager.fileExists(atPath: modelPath) else {
            Logger.shared.warning("Model file does not exist at: \(modelPath)")
            return false
        }
        
        // Check file size
        do {
            let attributes = try fileManager.attributesOfItem(atPath: modelPath)
            if let fileSize = attributes[.size] as? Int64 {
                let expectedSize = AppConstants.Whisper.expectedModelSize
                let tolerance = AppConstants.Whisper.modelSizeTolerance
                let minSize = expectedSize - tolerance
                let maxSize = expectedSize + tolerance
                
                if fileSize < minSize || fileSize > maxSize {
                    Logger.shared.warning("Model file size suspicious: \(fileSize) bytes (expected ~\(expectedSize))")
                    // Still return true, but log warning
                } else {
                    Logger.shared.debug("Model file validated: \(fileSize) bytes")
                }
            }
        } catch {
            Logger.shared.error("Failed to check model file attributes: \(error.localizedDescription)")
            return false
        }
        
        // Try to initialize model to check for corruption
        // This is done lazily in transcribe() to avoid blocking init
        return true
    }
    
    func getModelPath() -> String {
        return modelPath
    }
    
    func transcribe(audioFilePath: String) async throws -> String {
        guard isModelDownloaded() else {
            throw WhisperError.modelNotFound
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    // Initialize whisper context if needed
                    if self.whisperContext == nil {
                        Logger.shared.info("Initializing Whisper model from: \(self.modelPath)")
                        self.whisperContext = whisper_init_from_file(self.modelPath)
                        guard self.whisperContext != nil else {
                            Logger.shared.error("Failed to initialize Whisper model - file may be corrupted")
                            throw WhisperError.modelCorrupted
                        }
                        Logger.shared.info("Whisper model initialized successfully")
                    }
                    
                    // Load audio file
                    var audioData = try self.loadAudioFile(audioFilePath)
                    
                    // Setup parameters
                    var params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY)
                    params.print_progress = false
                    params.print_special = false
                    params.print_realtime = false
                    params.print_timestamps = false
                    params.n_threads = AppConstants.Whisper.threadCount
                    params.translate = false

                    // Run transcription with language parameter
                    // Use withCString to avoid memory leak from strdup
                    let transcriptionResult = "en".withCString { languagePtr in
                        params.language = UnsafeMutablePointer(mutating: languagePtr)
                        return audioData.withUnsafeMutableBufferPointer { buffer in
                            whisper_full(self.whisperContext, params, buffer.baseAddress, Int32(buffer.count))
                        }
                    }
                    
                    guard transcriptionResult == 0 else {
                        Logger.shared.error("Whisper transcription returned error code: \(transcriptionResult)")
                        throw WhisperError.transcriptionFailed
                    }
                    
                    // Get transcription text
                    let numSegments = whisper_full_n_segments(self.whisperContext)
                    var transcription = ""
                    
                    for i in 0..<numSegments {
                        if let cString = whisper_full_get_segment_text(self.whisperContext, i) {
                            transcription += String(cString: cString)
                        }
                    }
                    
                    let finalResult = transcription.trimmingCharacters(in: .whitespacesAndNewlines)
                    Logger.shared.info("Transcription completed: \(finalResult.prefix(50))...")
                    
                    continuation.resume(returning: finalResult)

                    // Schedule context release after delay
                    self.scheduleContextRelease()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func scheduleContextRelease() {
        // Cancel any existing scheduled release
        contextReleaseWorkItem?.cancel()

        // Schedule new release after delay
        let workItem = DispatchWorkItem { [weak self] in
            self?.releaseContext()
        }
        contextReleaseWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + AppConstants.Whisper.contextReleaseDelay, execute: workItem)
    }

    private func releaseContext() {
        if let context = whisperContext {
            whisper_free(context)
            whisperContext = nil
            Logger.shared.info("Whisper context released to free memory")
        }
    }
    
    private func loadAudioFile(_ path: String) throws -> [Float] {
        let fileURL = URL(fileURLWithPath: path)

        // Read the audio file
        let audioFile = try AVAudioFile(forReading: fileURL)

        // Target format: 16kHz, mono, float32
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: 16000,
            channels: 1,
            interleaved: false
        ) else {
            throw WhisperError.audioConversionFailed
        }

        // Create converter if sample rates don't match
        let sourceFormat = audioFile.processingFormat
        let frameCount = AVAudioFrameCount(audioFile.length)

        guard let converter = AVAudioConverter(from: sourceFormat, to: targetFormat) else {
            throw WhisperError.audioConversionFailed
        }

        // Allocate buffer for converted audio
        let capacity = AVAudioFrameCount(
            Double(frameCount) * targetFormat.sampleRate / sourceFormat.sampleRate
        )
        guard let convertedBuffer = AVAudioPCMBuffer(
            pcmFormat: targetFormat,
            frameCapacity: capacity
        ) else {
            throw WhisperError.audioConversionFailed
        }

        // Read source audio
        guard let inputBuffer = AVAudioPCMBuffer(
            pcmFormat: sourceFormat,
            frameCapacity: frameCount
        ) else {
            throw WhisperError.audioConversionFailed
        }

        try audioFile.read(into: inputBuffer)

        // Convert to target format
        var error: NSError?
        let inputBlock: AVAudioConverterInputBlock = { inNumPackets, outStatus in
            outStatus.pointee = .haveData
            return inputBuffer
        }

        converter.convert(to: convertedBuffer, error: &error, withInputFrom: inputBlock)

        if let error = error {
            throw error
        }

        // Extract float samples
        guard let floatData = convertedBuffer.floatChannelData else {
            throw WhisperError.audioConversionFailed
        }

        let samples = Array(UnsafeBufferPointer(
            start: floatData[0],
            count: Int(convertedBuffer.frameLength)
        ))

        return samples
    }
    
    deinit {
        contextReleaseWorkItem?.cancel()
        if let context = whisperContext {
            whisper_free(context)
        }
    }
}

// MARK: - Error Handling

enum WhisperError: LocalizedError {
    case modelNotFound
    case initializationFailed
    case modelCorrupted
    case transcriptionFailed
    case audioConversionFailed
    case audioTooLong

    var errorDescription: String? {
        switch self {
        case .modelNotFound:
            return "Whisper model not found. Please download ggml-small.en.bin"
        case .initializationFailed:
            return "Failed to initialize Whisper model"
        case .modelCorrupted:
            return "Whisper model file appears to be corrupted. Please re-download the model."
        case .transcriptionFailed:
            return "Transcription failed"
        case .audioConversionFailed:
            return "Failed to convert audio format. Please try recording again."
        case .audioTooLong:
            return "Audio recording is too long. Please keep recordings under 30 seconds for best results."
        }
    }
}

// MARK: - whisper.cpp C Interface
// These functions are provided by whisper.cpp via the bridging header
// No Swift declarations needed - they come from whisper.h

