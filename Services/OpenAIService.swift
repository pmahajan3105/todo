//
//  OpenAIService.swift
//  TodoApp
//
//  OpenAI API integration for task parsing using GPT-5 Nano
//

import Foundation

class OpenAIService {
    static let shared = OpenAIService()
    
    private let apiEndpoint = "https://api.openai.com/v1/chat/completions"
    private let model = "gpt-5-nano-2025-08-07"
    
    private init() {}
    
    func parseTaskFromTranscript(_ transcript: String) async throws -> String {
        Logger.shared.info("Parsing task from transcript: \(transcript.prefix(50))...")
        
        guard let apiKey = getAPIKey() else {
            Logger.shared.error("API key missing")
            throw OpenAIError.missingAPIKey
        }
        
        let systemPrompt = """
You are a task extraction assistant. Convert speech transcripts into clear, actionable task titles.

Rules:
1. Extract the core task from the transcript
2. Keep it concise (under 100 characters)
3. Start with an action verb when possible
4. Remove filler words and conversational phrases
5. Return ONLY the task title, nothing else
6. If there's a time reference, include it naturally

Examples:
Input: "Um, I need to remember to buy groceries tomorrow afternoon"
Output: Buy groceries tomorrow afternoon

Input: "Can you remind me to call mom later today?"
Output: Call mom later today

Input: "Pick up dry cleaning"
Output: Pick up dry cleaning
"""
        
        let requestBody: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": transcript]
            ],
            "temperature": 0.3,
            "max_tokens": 50
        ]
        
        var request = URLRequest(url: URL(string: apiEndpoint)!)
        request.httpMethod = "POST"
        request.timeoutInterval = AppConstants.Network.apiTimeout
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            // Handle network errors
            Logger.shared.error("Network error: \(error.localizedDescription)")
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost:
                throw OpenAIError.networkUnavailable
            case .timedOut:
                throw OpenAIError.timeout
            default:
                throw OpenAIError.networkError(error.localizedDescription)
            }
        } catch {
            Logger.shared.error("Unexpected error: \(error.localizedDescription)")
            throw OpenAIError.networkError(error.localizedDescription)
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw OpenAIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            // Try to parse OpenAI's error message
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                Logger.shared.error("OpenAI API error (\(httpResponse.statusCode)): \(message)")
                
                // Check for rate limiting
                if httpResponse.statusCode == 429 {
                    throw OpenAIError.rateLimitExceeded
                }
                
                throw OpenAIError.apiError(message: message, statusCode: httpResponse.statusCode)
            }
            
            Logger.shared.error("HTTP error: \(httpResponse.statusCode)")
            throw OpenAIError.httpError(statusCode: httpResponse.statusCode)
        }
        
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let choices = json?["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw OpenAIError.invalidResponse
        }
        
        let result = content.trimmingCharacters(in: .whitespacesAndNewlines)
        Logger.shared.info("Task parsed successfully: \(result)")
        return result
    }
    
    // MARK: - API Key Management
    
    func saveAPIKey(_ key: String) {
        KeychainHelper.save(key: "openai_api_key", value: key)
    }
    
    func getAPIKey() -> String? {
        return KeychainHelper.retrieve(key: "openai_api_key")
    }
    
    func hasAPIKey() -> Bool {
        return getAPIKey() != nil
    }

    // Validate API key by making a cheap test call
    func validateAPIKey(_ key: String) async -> Bool {
        let testEndpoint = "https://api.openai.com/v1/models"

        var request = URLRequest(url: URL(string: testEndpoint)!)
        request.httpMethod = "GET"
        request.timeoutInterval = AppConstants.Network.validationTimeout
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                let isValid = (200...299).contains(httpResponse.statusCode)
                Logger.shared.info("API key validation: \(isValid ? "valid" : "invalid")")
                return isValid
            }
            return false
        } catch {
            Logger.shared.warning("API key validation failed: \(error.localizedDescription)")
            return false
        }
    }
}

// MARK: - Error Handling

enum OpenAIError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case httpError(statusCode: Int)
    case apiError(message: String, statusCode: Int)
    case networkUnavailable
    case timeout
    case networkError(String)
    case rateLimitExceeded

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "OpenAI API key is missing. Please add it in settings."
        case .invalidResponse:
            return "Invalid response from OpenAI API."
        case .httpError(let statusCode):
            return "HTTP error: \(statusCode)"
        case .apiError(let message, let statusCode):
            return "OpenAI API error (\(statusCode)): \(message)"
        case .networkUnavailable:
            return "No internet connection. Please check your network and try again."
        case .timeout:
            return "Request timed out. Please try again."
        case .networkError(let message):
            return "Network error: \(message)"
        case .rateLimitExceeded:
            return "Rate limit exceeded. Please wait a moment and try again."
        }
    }
}

// MARK: - Keychain Helper

class KeychainHelper {
    static func save(key: String, value: String) {
        let data = value.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    
    static func retrieve(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        
        return value
    }
}

