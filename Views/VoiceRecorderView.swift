//
//  VoiceRecorderView.swift
//  TodoApp
//
//  Voice recording interface with Whisper transcription
//

import SwiftUI
import AVFoundation

struct VoiceRecorderView: View {
    @Binding var isPresented: Bool
    var onError: (String) -> Void
    
    @StateObject private var recorder = VoiceRecorder()
    @State private var processingState: ProcessingState = .idle
    @State private var autoStarted = false
    @State private var isProcessing = false  // Prevent multiple simultaneous recordings
    @State private var smoothedAudioLevel: Float = 0.0  // Smoothed audio level for less jittery visualization
    
    enum ProcessingState {
        case idle
        case recording
        case transcribing
        case parsing
        case saving
        case done
        case error(String)
        
        var message: String {
            switch self {
            case .idle: return "Ready to record"
            case .recording: return "Listening..."
            case .transcribing: return "Converting speech to text..."
            case .parsing: return "Creating task..."
            case .saving: return "Saving..."
            case .done: return "Done!"
            case .error(let msg): return msg
            }
        }
        
        var isProcessing: Bool {
            switch self {
            case .transcribing, .parsing, .saving: return true
            default: return false
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 32) {
            // Animated Waveform or Pulse
            ZStack {
                // Pulsing background circles for recording
                if case .recording = processingState {
                    ForEach(0..<3) { index in
                        Circle()
                            .stroke(Color.red.opacity(0.3), lineWidth: 2)
                            .frame(width: 100, height: 100)
                            .scaleEffect(recorder.isRecording ? 1.5 + (Double(index) * 0.3) : 1.0)
                            .opacity(recorder.isRecording ? 0.0 : 1.0)
                            .animation(
                                .easeOut(duration: 1.5)
                                .repeatForever(autoreverses: false)
                                .delay(Double(index) * 0.3),
                                value: recorder.isRecording
                            )
                    }
                }
                
                // Center icon
                Circle()
                    .fill(iconBackgroundColor)
                    .frame(width: 100, height: 100)
                    .shadow(color: iconBackgroundColor.opacity(0.3), radius: 10, x: 0, y: 4)
                
                Image(systemName: iconName)
                    .font(.system(size: 40))
                    .foregroundColor(.white)
            }
            .frame(height: 150)
            
            // Status Pills
            VStack(spacing: 12) {
                StatusPill(
                    icon: "mic.fill",
                    text: "Listening",
                    isActive: isListening,
                    color: .red
                )
                
                StatusPill(
                    icon: "waveform",
                    text: "Transcribing",
                    isActive: isTranscribing,
                    color: .blue
                )
                
                StatusPill(
                    icon: "sparkles",
                    text: "Creating task",
                    isActive: isParsing,
                    color: .purple
                )
            }
            
            // Error message
            if case .error(let message) = processingState {
                Text(message)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Spacer()
            
            // Instructions or buttons
            if case .idle = processingState {
                Text("Hold Cmd+Shift+T to record")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else if case .recording = processingState {
                VStack(spacing: 8) {
                    Text("Release keys to stop")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    // Audio level indicator
                    HStack(spacing: 4) {
                        ForEach(0..<10) { index in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(audioLevelForBar(index) ? Color.red : Color.gray.opacity(0.3))
                                .frame(width: 4, height: CGFloat(8 + index * 2))
                        }
                    }
                    .frame(height: 28)
                }
            }
            
            // Action button (only for errors or close)
            if case .error(_) = processingState {
                Button("Try Again") {
                    processingState = .idle
                }
                .buttonStyle(.borderedProminent)
            } else if !processingState.isProcessing && !recorder.isRecording {
                Button("Close") {
                    isPresented = false
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(32)
        .frame(width: 400, height: 500)
        .onAppear {
            autoStarted = false  // Reset flag so keyboard shortcut works on subsequent uses
            isProcessing = false
            requestMicrophonePermission()
        }
        .onDisappear {
            // Cleanup if window closes during recording
            if recorder.isRecording {
                recorder.stopRecording()  // This also invalidates the recording timer
            }
            // Reset smoothed audio level
            smoothedAudioLevel = 0.0
        }
        .onReceive(NotificationCenter.default.publisher(for: .startRecording)) { _ in
            if !autoStarted && !recorder.isRecording && !isProcessing {
                autoStarted = true
                startRecording()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .stopRecording)) { _ in
            if recorder.isRecording {
                stopRecording()
            }
        }
    }
    
    // Computed properties for state
    private var isListening: Bool {
        if case .recording = processingState { return true }
        return false
    }
    
    private var isTranscribing: Bool {
        if case .transcribing = processingState { return true }
        return false
    }
    
    private var isParsing: Bool {
        if case .parsing = processingState { return true }
        return false
    }
    
    private var iconName: String {
        switch processingState {
        case .idle: return "mic.fill"
        case .recording: return "mic.fill"
        case .transcribing: return "waveform"
        case .parsing: return "sparkles"
        case .saving: return "checkmark"
        case .done: return "checkmark.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }
    
    private var iconBackgroundColor: Color {
        switch processingState {
        case .idle: return .blue
        case .recording: return .red
        case .transcribing: return .blue
        case .parsing: return .purple
        case .saving: return .green
        case .done: return .green
        case .error: return .red
        }
    }
    
    // Audio level visualization helper with smoothing
    private func audioLevelForBar(_ index: Int) -> Bool {
        // Apply exponential moving average for smooth visualization
        // Smoothing factor: 0.7 = keep 70% of old value, 30% new value
        smoothedAudioLevel = smoothedAudioLevel * 0.7 + recorder.audioLevel * 0.3

        // Convert dB to 0-1 range (typical range: -60 to 0 dB)
        let normalizedLevel = (smoothedAudioLevel + 60) / 60.0
        let threshold = Double(index) / 10.0
        return normalizedLevel > threshold
    }
    
    private func requestMicrophonePermission() {
        #if os(macOS)
        // macOS: Check current authorization status
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            break // Already authorized
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                if !granted {
                    DispatchQueue.main.async {
                        processingState = .error("Microphone permission denied")
                    }
                }
            }
        case .denied, .restricted:
            DispatchQueue.main.async {
                processingState = .error("Microphone access denied. Enable in System Settings → Privacy & Security → Microphone")
            }
        @unknown default:
            break
        }
        #else
        // iOS fallback (if ever needed)
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            if !granted {
                DispatchQueue.main.async {
                    processingState = .error("Microphone permission denied")
                }
            }
        }
        #endif
    }
    
    private func startRecording() {
        guard !isProcessing else { return }  // Prevent multiple recordings
        
        do {
            // Check disk space before recording
            if !checkDiskSpace() {
                processingState = .error("Not enough disk space. Please free up some space and try again.")
                return
            }
            
            try recorder.startRecording()
            isProcessing = true
            processingState = .recording
        } catch {
            processingState = .error("Failed to start recording: \(error.localizedDescription)")
            isProcessing = false
        }
    }
    
    private func checkDiskSpace() -> Bool {
        let tempDir = FileManager.default.temporaryDirectory
        do {
            let attributes = try FileManager.default.attributesOfFileSystem(forPath: tempDir.path)
            if let freeSpace = attributes[.systemFreeSize] as? Int64 {
                return freeSpace > AppConstants.DiskSpace.minimumRequired
            }
        } catch {
            Logger.shared.warning("Could not check disk space: \(error.localizedDescription)")
            // If we can't check, assume we have space
        }
        return true
    }
    
    private func stopRecording() {
        let result = recorder.stopRecording()

        if result.tooShort {
            processingState = .error("Recording too short. Hold for at least 1 second.")
            return
        }

        guard let audioURL = result.url else {
            processingState = .error("Failed to save recording")
            return
        }

        processRecording(audioURL: audioURL)
    }
    
    private func processRecording(audioURL: URL) {
        Task { @MainActor in
            do {
                // Step 1: Transcribe audio with Whisper
                processingState = .transcribing
                
                // Check if Whisper model is available
                if !WhisperService.shared.isModelDownloaded() {
                    throw RecordingError.whisperModelMissing
                }
                
                // Check audio duration before transcribing
                let audioDuration = try getAudioDuration(audioURL: audioURL)
                if audioDuration > AppConstants.Recording.optimalDuration {
                    Logger.shared.warning("Audio duration (\(audioDuration)s) exceeds optimal length (\(AppConstants.Recording.optimalDuration)s)")
                    // Still process, but log warning
                }
                
                let transcript = try await WhisperService.shared.transcribe(audioFilePath: audioURL.path)
                
                // Trim and validate transcript
                let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else {
                    throw RecordingError.emptyTranscript
                }
                
                // Step 2: Parse task with GPT-5 Nano
                processingState = .parsing
                let taskTitle = try await OpenAIService.shared.parseTaskFromTranscript(trimmed)
                
                // Validate task title
                let validatedTitle = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !validatedTitle.isEmpty else {
                    throw RecordingError.emptyTaskTitle
                }
                
                // Step 3: Save to database
                processingState = .saving
                try DatabaseManager.shared.addTask(title: validatedTitle)
                
                // Step 4: Done
                processingState = .done
                isProcessing = false
                
                // Close after a brief delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    isPresented = false
                }
                
            } catch {
                let errorMsg = getActionableErrorMessage(from: error)
                processingState = .error(errorMsg)
                isProcessing = false
                onError(errorMsg)
                Logger.shared.error("Recording processing failed: \(error.localizedDescription)")
            }
            
            // Cleanup temp file
            try? FileManager.default.removeItem(at: audioURL)
        }
    }
    
    private func getAudioDuration(audioURL: URL) throws -> TimeInterval {
        let audioFile = try AVAudioFile(forReading: audioURL)
        let duration = Double(audioFile.length) / audioFile.fileFormat.sampleRate
        return duration
    }
    
    private func getActionableErrorMessage(from error: Error) -> String {
        // Provide actionable error messages
        if let whisperError = error as? WhisperError {
            switch whisperError {
            case .modelNotFound:
                return "Whisper model not found. Go to Settings to download it."
            case .modelCorrupted:
                return "Model file is corrupted. Please re-download from Settings."
            case .audioTooLong:
                return "Recording too long. Try keeping it under 30 seconds."
            default:
                return whisperError.localizedDescription ?? "Transcription failed. Please try again."
            }
        }
        
        if let openAIError = error as? OpenAIError {
            switch openAIError {
            case .networkUnavailable:
                return "No internet connection. Check your network and try again."
            case .timeout:
                return "Request timed out. Please try again."
            case .rateLimitExceeded:
                return "Rate limit exceeded. Wait a moment and try again."
            case .missingAPIKey:
                return "API key missing. Add it in Settings."
            default:
                return openAIError.localizedDescription ?? "Task parsing failed. Please try again."
            }
        }
        
        if let dbError = error as? DatabaseError {
            switch dbError {
            case .databaseLocked:
                return "Database is locked. Please try again in a moment."
            default:
                return dbError.localizedDescription ?? "Failed to save task. Please try again."
            }
        }
        
        // Generic error
        return error.localizedDescription
    }
}

// MARK: - Voice Recorder

class VoiceRecorder: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var audioLevel: Float = 0.0  // For recording quality feedback

    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var recordingStartTime: Date?
    private var recordingTimer: Timer?
    
    func startRecording() throws {
        let tempDir = FileManager.default.temporaryDirectory
        recordingURL = tempDir.appendingPathComponent(UUID().uuidString).appendingPathExtension("m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: AppConstants.Recording.sampleRate,
            AVNumberOfChannelsKey: AppConstants.Recording.channels,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        audioRecorder = try AVAudioRecorder(url: recordingURL!, settings: settings)
        audioRecorder?.isMeteringEnabled = true  // Enable metering for audio level
        audioRecorder?.record()
        recordingStartTime = Date()
        isRecording = true
        
        // Start timer to monitor duration and audio levels
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] timer in
            guard let self = self, let recorder = self.audioRecorder else {
                timer.invalidate()
                return
            }
            
            // Update audio level
            recorder.updateMeters()
            self.audioLevel = recorder.averagePower(forChannel: 0)
            
            // Check if exceeded max duration
            if let startTime = self.recordingStartTime {
                let duration = Date().timeIntervalSince(startTime)
                if duration >= AppConstants.Recording.maxDuration {
                    timer.invalidate()
                    // Post notification to stop recording
                    NotificationCenter.default.post(name: .stopRecording, object: nil)
                }
            }
        }
    }
    
    func stopRecording() -> (url: URL?, tooShort: Bool) {
        recordingTimer?.invalidate()
        recordingTimer = nil
        audioRecorder?.stop()
        isRecording = false
        audioLevel = 0.0

        // Check if recording was too short
        let duration = Date().timeIntervalSince(recordingStartTime ?? Date())
        let tooShort = duration < AppConstants.Recording.minDuration

        return (recordingURL, tooShort)
    }
    
    deinit {
        recordingTimer?.invalidate()
    }
}

// MARK: - Errors

enum RecordingError: LocalizedError {
    case whisperModelMissing
    case emptyTranscript
    case emptyTaskTitle
    case recordingTooLong
    
    var errorDescription: String? {
        switch self {
        case .whisperModelMissing:
            return "Whisper model not found. Please download the model first."
        case .emptyTranscript:
            return "Could not transcribe audio. Please try again."
        case .emptyTaskTitle:
            return "Could not create task from transcript. Please try again."
        case .recordingTooLong:
            return "Recording too long. Maximum 60 seconds."
        }
    }
}

// MARK: - Status Pill Component

struct StatusPill: View {
    let icon: String
    let text: String
    let isActive: Bool
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon with pulse animation
            ZStack {
                if isActive {
                    Circle()
                        .fill(color.opacity(0.2))
                        .frame(width: 32, height: 32)
                        .scaleEffect(isActive ? 1.3 : 1.0)
                        .opacity(isActive ? 0.0 : 1.0)
                        .animation(
                            .easeOut(duration: 1.0)
                            .repeatForever(autoreverses: false),
                            value: isActive
                        )
                }
                
                Circle()
                    .fill(isActive ? color : Color.secondary.opacity(0.2))
                    .frame(width: 32, height: 32)
                
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(isActive ? .white : .secondary)
            }
            
            // Text
            Text(text)
                .font(.system(size: 15, weight: isActive ? .semibold : .regular))
                .foregroundColor(isActive ? .primary : .secondary)
            
            Spacer()
            
            // Checkmark or loading indicator
            if isActive {
                ProgressView()
                    .scaleEffect(0.7)
                    .frame(width: 16, height: 16)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(isActive ? color.opacity(0.1) : Color.secondary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(isActive ? color.opacity(0.3) : Color.clear, lineWidth: 2)
        )
        .animation(.easeInOut(duration: 0.3), value: isActive)
    }
}

#Preview {
    VStack(spacing: 16) {
        StatusPill(icon: "mic.fill", text: "Listening", isActive: true, color: .red)
        StatusPill(icon: "waveform", text: "Transcribing", isActive: false, color: .blue)
        StatusPill(icon: "sparkles", text: "Creating task", isActive: false, color: .purple)
    }
    .padding()
}

#Preview("Recorder View") {
    VoiceRecorderView(
        isPresented: .constant(true),
        onError: { _ in }
    )
}

