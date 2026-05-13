import Foundation
import SwiftData

enum Priority: Int, Codable, CaseIterable {
    case urgent = 0
    case high = 1
    case medium = 2
    case low = 3

    var displayName: String {
        switch self {
        case .urgent: return "Urgent"
        case .high:   return "High"
        case .medium: return "Medium"
        case .low:    return "Low"
        }
    }

    static func from(_ string: String) -> Priority {
        switch string.lowercased() {
        case "urgent": return .urgent
        case "high":   return .high
        case "low":    return .low
        default:       return .medium
        }
    }
}

@Model
final class Dump {
    var createdAt: Date
    var transcript: String
    var summary: String?
    var reassurance: String?
    /// One of: "pending", "processing", "done", "failed"
    var processingState: String

    @Relationship(deleteRule: .cascade, inverse: \BrainTask.dump)
    var tasks: [BrainTask] = []

    init(transcript: String) {
        self.createdAt = Date()
        self.transcript = transcript
        self.processingState = "pending"
    }
}

/// Named `BrainTask` to avoid colliding with Swift's `_Concurrency.Task`.
@Model
final class BrainTask {
    var createdAt: Date
    var title: String
    var details: String?
    var category: String
    /// Stored as Int so SortDescriptor orders correctly (urgent=0 first).
    var priorityRaw: Int
    var dueHint: String?
    var dueDate: Date?
    var completed: Bool
    var completedAt: Date?

    var dump: Dump?

    var priority: Priority {
        get { Priority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    init(
        title: String,
        category: String = "General",
        priority: Priority = .medium,
        details: String? = nil,
        dueHint: String? = nil,
        dueDate: Date? = nil,
        dump: Dump? = nil
    ) {
        self.createdAt = Date()
        self.title = title
        self.details = details
        self.category = category
        self.priorityRaw = priority.rawValue
        self.dueHint = dueHint
        self.dueDate = dueDate
        self.completed = false
        self.dump = dump
    }
}
