//
//  TodoListView.swift
//  TodoApp
//
//  Main task list view with desktop widget styling
//

import SwiftUI
import AppKit

struct TodoListView: View {
    @EnvironmentObject var databaseManager: DatabaseManager
    @State private var showingRecorder = false
    @State private var showingSettings = false
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Tasks")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: { showingSettings = true }) {
                    Image(systemName: "gear")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Settings")
            }
            .padding()
            .background(Color(nsColor: .windowBackgroundColor))
            
            Divider()
            
            // Task List
            if databaseManager.tasks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checklist")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary.opacity(0.5))
                    
                    Text("No tasks yet")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Press Record to add your first task")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.7))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(databaseManager.tasks) { task in
                            TaskRowView(task: task)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            
            // Error Message
            if let error = errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(Color.red.opacity(0.1))
            }
            
            Divider()
            
            // Record Button
            Button(action: { showingRecorder = true }) {
                HStack {
                    Image(systemName: "mic.fill")
                    Text("Record Task")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .padding()
        }
        .frame(width: 300, height: 400)
        .sheet(isPresented: $showingRecorder) {
            VoiceRecorderView(isPresented: $showingRecorder, onError: { error in
                errorMessage = error
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    errorMessage = nil
                }
            })
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(isPresented: $showingSettings)
        }
        .onReceive(NotificationCenter.default.publisher(for: .showVoiceRecorder)) { _ in
            showingRecorder = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .startRecording)) { _ in
            showingRecorder = true
        }
    }
}

// MARK: - Notification Name Extension (if not already defined in TodoApp.swift)
extension Notification.Name {
    static let showVoiceRecorder = Notification.Name("showVoiceRecorder")
    static let startRecording = Notification.Name("startRecording")
    static let stopRecording = Notification.Name("stopRecording")
}

// MARK: - Task Row

struct TaskRowView: View {
    let task: Task
    @EnvironmentObject var databaseManager: DatabaseManager
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Checkbox
            Button(action: toggleCompletion) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundColor(task.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)
            
            // Task Title
            Text(task.title)
                .font(.body)
                .strikethrough(task.isCompleted)
                .foregroundColor(task.isCompleted ? .secondary : .primary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Delete Button (visible on hover)
            if isHovered {
                Button(action: deleteTask) {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(isHovered ? Color.secondary.opacity(0.1) : Color.clear)
        .cornerRadius(6)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
    
    private func toggleCompletion() {
        do {
            try databaseManager.markComplete(task.id, isCompleted: !task.isCompleted)
        } catch {
            print("❌ Failed to update task: \(error)")
        }
    }
    
    private func deleteTask() {
        withAnimation {
            do {
                try databaseManager.deleteTask(task.id)
            } catch {
                print("❌ Failed to delete task: \(error)")
            }
        }
    }
}

#Preview {
    TodoListView()
        .environmentObject(DatabaseManager.shared)
}

