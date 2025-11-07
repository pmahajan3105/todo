//
//  SettingsView.swift
//  TodoApp
//
//  Settings for API key configuration
//

import SwiftUI

struct SettingsView: View {
    @Binding var isPresented: Bool
    @State private var apiKey: String = ""
    @State private var showingSaved = false
    @State private var isValidating = false
    @State private var validationError: String?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Settings")
                .font(.title2)
                .fontWeight(.semibold)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 12) {
                Text("OpenAI API Key")
                    .font(.headline)
                
                Text("Required for task parsing with GPT-5 Nano")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                SecureField("sk-...", text: $apiKey)
                    .textFieldStyle(.roundedBorder)
                
                Link("Get API Key →", destination: URL(string: "https://platform.openai.com/api-keys")!)
                    .font(.caption)
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(8)
            
            Divider()
            
            // Keyboard Shortcut Status
            VStack(alignment: .leading, spacing: 12) {
                Text("Keyboard Shortcut")
                    .font(.headline)
                
                if KeyboardShortcutManager.shared.hasConflict {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Shortcut Conflict")
                                .font(.body)
                            if let message = KeyboardShortcutManager.shared.conflictMessage {
                                Text(message)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                } else {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Cmd+Shift+T registered")
                            .font(.body)
                    }
                }
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(8)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Whisper Model")
                    .font(.headline)
                
                if WhisperService.shared.isModelDownloaded() {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Model installed")
                            .font(.body)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Model not found")
                                .font(.body)
                        }
                        
                        Text("Download ggml-small.en.bin to:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text(WhisperService.shared.getModelPath())
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.secondary)
                            .textSelection(.enabled)
                            .padding(8)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(4)
                        
                        Link("Download Guide →", destination: URL(string: "https://github.com/ggerganov/whisper.cpp#download-whisper-model")!)
                            .font(.caption)
                    }
                }
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(8)
            
            // Validation feedback
            if isValidating {
                HStack(spacing: 8) {
                    ProgressView()
                        .scaleEffect(0.7)
                    Text("Validating API key...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else if let error = validationError {
                Text("✗ \(error)")
                    .font(.caption)
                    .foregroundColor(.red)
            } else if showingSaved {
                Text("✓ API key validated and saved")
                    .font(.caption)
                    .foregroundColor(.green)
            }

            Spacer()
            
            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                Button(isValidating ? "Validating..." : "Save") {
                    saveSettings()
                }
                .buttonStyle(.borderedProminent)
                .disabled(apiKey.isEmpty || isValidating)
            }
        }
        .padding()
        .frame(width: 500, height: 500)
        .onAppear {
            if let existingKey = OpenAIService.shared.getAPIKey() {
                apiKey = existingKey
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .apiKeyInvalid)) { _ in
            validationError = "API key is invalid. Please update it."
        }
    }
    
    private func saveSettings() {
        isValidating = true
        validationError = nil
        showingSaved = false

        Task {
            let isValid = await OpenAIService.shared.validateAPIKey(apiKey)

            await MainActor.run {
                isValidating = false

                if isValid {
                    OpenAIService.shared.saveAPIKey(apiKey)
                    showingSaved = true

                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        isPresented = false
                    }
                } else {
                    validationError = "Invalid API key. Please check and try again."
                }
            }
        }
    }
}

#Preview {
    SettingsView(isPresented: .constant(true))
}

