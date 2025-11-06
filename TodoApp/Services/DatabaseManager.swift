//
//  DatabaseManager.swift
//  TodoApp
//
//  SQLite database manager using GRDB
//

import Foundation
import GRDB

class DatabaseManager: ObservableObject {
    static let shared = DatabaseManager()
    
    private var dbQueue: DatabaseQueue?
    @Published var tasks: [Task] = []
    @Published var lastError: DatabaseError?
    
    private let currentSchemaVersion: Int = 1
    
    private init() {}
    
    func initialize() {
        do {
            let fileManager = FileManager.default
            let appSupportURL = try fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            
            let dbFolderURL = appSupportURL.appendingPathComponent("TodoApp", isDirectory: true)
            try fileManager.createDirectory(at: dbFolderURL, withIntermediateDirectories: true)
            
            let dbURL = dbFolderURL.appendingPathComponent("tasks.db")
            dbQueue = try DatabaseQueue(path: dbURL.path)
            
            try migrateDatabaseIfNeeded()
            try createTableIfNeeded()
            try loadTasks()
            
            Logger.shared.info("Database initialized at: \(dbURL.path)")
        } catch {
            let dbError = DatabaseError.initializationFailed(error.localizedDescription)
            lastError = dbError
            Logger.shared.error("Database initialization failed: \(error.localizedDescription)")
        }
    }
    
    private func migrateDatabaseIfNeeded() throws {
        guard let dbQueue = dbQueue else { return }
        
        try dbQueue.write { db in
            // Get current schema version using proper GRDB API
            var version: Int = 0
            if let row = try? Row.fetchOne(db, sql: "PRAGMA user_version"),
               let v = row["user_version"] as? Int64 {
                version = Int(v)
            }
            
            if version < currentSchemaVersion {
                Logger.shared.info("Migrating database from version \(version) to \(currentSchemaVersion)")
                
                // Perform migrations based on version
                if version == 0 {
                    // Initial migration - schema already created by createTableIfNeeded
                    // Just update version
                }
                // Future migrations: if version == 1 { ... }
                
                // Update schema version
                try db.execute(sql: "PRAGMA user_version = \(currentSchemaVersion)")
                Logger.shared.info("Database migration completed")
            }
        }
    }
    
    private func createTableIfNeeded() throws {
        try dbQueue?.write { db in
            try db.create(table: "tasks", ifNotExists: true) { t in
                t.column("id", .text).primaryKey().notNull()
                t.column("title", .text).notNull()
                t.column("createdAt", .datetime).notNull()
                t.column("isCompleted", .boolean).notNull().defaults(to: false)
            }
        }
    }
    
    // MARK: - CRUD Operations
    
    func addTask(title: String) throws {
        // Validate and sanitize title
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DatabaseError.invalidTitle("Task title cannot be empty")
        }
        
        guard trimmed.count <= AppConstants.Task.maxTitleLength else {
            throw DatabaseError.invalidTitle("Task title too long (max \(AppConstants.Task.maxTitleLength) characters)")
        }
        
        // Sanitize: remove control characters
        let sanitized = trimmed.components(separatedBy: .controlCharacters).joined()
        
        let task = Task(title: sanitized)
        do {
            guard let dbQueue = dbQueue else {
                throw DatabaseError.initializationFailed("Database not initialized")
            }
            
            try dbQueue.write { db in
                try task.insert(db)
            }
            try loadTasks()
            Logger.shared.info("Task added: \(sanitized.prefix(50))")
        } catch let error as DatabaseError {
            lastError = error
            Logger.shared.error("Failed to add task: \(error.localizedDescription ?? "Unknown error")")
            throw error
        } catch {
            // Check for SQLite locked errors
            let errorString = error.localizedDescription.lowercased()
            if errorString.contains("locked") || errorString.contains("busy") {
                let dbError = DatabaseError.databaseLocked
                lastError = dbError
                Logger.shared.error("Database locked while adding task")
                throw dbError
            }
            
            let dbError = DatabaseError.saveFailed(error.localizedDescription)
            lastError = dbError
            Logger.shared.error("Failed to add task: \(error.localizedDescription)")
            throw dbError
        }
    }
    
    func getTasks() throws -> [Task] {
        guard let dbQueue = dbQueue else { return [] }
        return try dbQueue.read { db in
            try Task
                .order(Task.Columns.createdAt.desc)
                .fetchAll(db)
        }
    }
    
    func markComplete(_ taskId: UUID, isCompleted: Bool) throws {
        guard let dbQueue = dbQueue else {
            throw DatabaseError.initializationFailed("Database not initialized")
        }
        
        do {
            try dbQueue.write { db in
                if var task = try Task.fetchOne(db, key: ["id": taskId.uuidString]) {
                    task.isCompleted = isCompleted
                    try task.update(db)
                }
            }
            try loadTasks()
        } catch {
            let errorString = error.localizedDescription.lowercased()
            if errorString.contains("locked") || errorString.contains("busy") {
                throw DatabaseError.databaseLocked
            }
            Logger.shared.error("Failed to mark task complete: \(error.localizedDescription)")
            throw DatabaseError.saveFailed(error.localizedDescription)
        }
    }
    
    func deleteTask(_ taskId: UUID) throws {
        guard let dbQueue = dbQueue else {
            throw DatabaseError.initializationFailed("Database not initialized")
        }
        
        do {
            try dbQueue.write { db in
                try Task.deleteOne(db, key: ["id": taskId.uuidString])
            }
            try loadTasks()
        } catch {
            let errorString = error.localizedDescription.lowercased()
            if errorString.contains("locked") || errorString.contains("busy") {
                throw DatabaseError.databaseLocked
            }
            Logger.shared.error("Failed to delete task: \(error.localizedDescription)")
            throw DatabaseError.saveFailed(error.localizedDescription)
        }
    }
    
    private func loadTasks() throws {
        DispatchQueue.main.async { [weak self] in
            do {
                self?.tasks = try self?.getTasks() ?? []
                self?.lastError = nil
            } catch {
                let dbError = DatabaseError.loadFailed(error.localizedDescription)
                self?.lastError = dbError
                Logger.shared.error("Failed to load tasks: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Database Errors

enum DatabaseError: LocalizedError {
    case initializationFailed(String)
    case invalidTitle(String)
    case saveFailed(String)
    case loadFailed(String)
    case databaseLocked
    
    var errorDescription: String? {
        switch self {
        case .initializationFailed(let msg):
            return "Database initialization failed: \(msg)"
        case .invalidTitle(let msg):
            return msg
        case .saveFailed(let msg):
            return "Failed to save task: \(msg)"
        case .loadFailed(let msg):
            return "Failed to load tasks: \(msg)"
        case .databaseLocked:
            return "Database is locked. Please try again."
        }
    }
}

