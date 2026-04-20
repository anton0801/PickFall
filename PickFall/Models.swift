import SwiftUI
import Combine

// MARK: - Card Item

struct CardItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var note: String = ""
    var tag: String = ""
    var priority: Priority = .none
    var createdAt: Date = Date()
    var containerID: UUID?
    var listID: UUID?
    var isCompleted: Bool = false
    var amount: Double?

    enum Priority: String, Codable, CaseIterable {
        case none, low, medium, high
        var color: Color {
            switch self {
            case .none: return .pfTextMuted
            case .low: return .pfTertiary
            case .medium: return .pfAmber
            case .high: return .pfCrimson
            }
        }
        var label: String {
            switch self {
            case .none: return "None"
            case .low: return "Low"
            case .medium: return "Medium"
            case .high: return "High"
            }
        }
    }
}

// MARK: - Container (Bucket)

struct Container: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var icon: String
    var colorHex: String
    var boardID: UUID?
    var sortOrder: Int = 0

    var color: Color { Color(hex: colorHex) }

    static let defaultContainers: [Container] = [
        Container(name: "Important", icon: "flame.fill", colorHex: "#FF4D6D"),
        Container(name: "Later", icon: "clock.fill", colorHex: "#FFB547"),
        Container(name: "Done", icon: "checkmark.circle.fill", colorHex: "#00D9C0"),
        Container(name: "Skip", icon: "xmark.circle.fill", colorHex: "#8B8BB8")
    ]
}

// MARK: - Sorting Board

struct SortingBoard: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var mode: BoardMode
    var createdAt: Date = Date()
    var containers: [Container] = []

    enum BoardMode: String, Codable, CaseIterable {
        case general = "General"
        case tasks = "Tasks"
        case budget = "Budget"
        case decision = "Decision"
        case notes = "Notes"

        var icon: String {
            switch self {
            case .general: return "square.grid.2x2"
            case .tasks: return "checkmark.square"
            case .budget: return "dollarsign.circle"
            case .decision: return "scale.3d"
            case .notes: return "note.text"
            }
        }
        var color: Color {
            switch self {
            case .general: return .pfPrimary
            case .tasks: return .pfTertiary
            case .budget: return .pfAmber
            case .decision: return .pfSecondary
            case .notes: return Color(hex: "#9C87FF")
            }
        }
    }
}

// MARK: - Smart List

struct SmartList: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var type: ListType
    var createdAt: Date = Date()
    var colorHex: String = "#7C6FFF"
    var icon: String = "list.bullet"
    var items: [CardItem] = []

    var color: Color { Color(hex: colorHex) }

    enum ListType: String, Codable, CaseIterable {
        case shopping = "Shopping"
        case tasks = "Tasks"
        case ideas = "Ideas"
        case custom = "Custom"

        var icon: String {
            switch self {
            case .shopping: return "cart.fill"
            case .tasks: return "checklist"
            case .ideas: return "lightbulb.fill"
            case .custom: return "folder.fill"
            }
        }
    }
}

// MARK: - Stats

struct SortingStats: Codable {
    var totalSorted: Int = 0
    var totalDeferred: Int = 0
    var totalCompleted: Int = 0
    var sessionsCount: Int = 0
    var lastSession: Date?
    var dailyGoal: Int = 10
}

// MARK: - History Entry

struct HistoryEntry: Identifiable, Codable {
    var id: UUID = UUID()
    var boardName: String
    var itemCount: Int
    var date: Date = Date()
    var mode: SortingBoard.BoardMode
}

// MARK: - User Profile

struct UserProfile: Codable {
    var displayName: String = ""
    var email: String = ""
    var avatarColorHex: String = "#7C6FFF"
    var isDemoAccount: Bool = false

    var avatarColor: Color { Color(hex: avatarColorHex) }
    var initials: String {
        let parts = displayName.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }
        return String(displayName.prefix(2)).uppercased()
    }
}

// MARK: - Smart Suggestion

struct SmartSuggestion: Identifiable {
    var id: UUID = UUID()
    var item: CardItem
    var suggestedContainer: Container
    var confidence: Double
    var reason: String
}
