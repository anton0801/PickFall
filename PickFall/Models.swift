import SwiftUI
import Combine

// MARK: - Card Item

enum HarvestVerificationEvent {
    case starting
    case received(Bool)
    case errored(PickFallErrors)
}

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

struct ChunkFile {
    static let harvest = "pf_harvest.json"
    static let breadcrumbs = "pf_breadcrumbs.json"
    static let ripeURL = "pf_ripe_url.txt"
    static let ripeMode = "pf_ripe_mode.txt"
    static let pristine = "pf_pristine.flag"
    static let consentBlessed = "pf_consent_yes.flag"
    static let consentDeclined = "pf_consent_no.flag"
    static let consentTouched = "pf_consent_at.txt"
}

struct LegacyKey {
    static let pushURL = "temp_url"
    static let fcm = "fcm_token"
    static let push = "push_token"
    static let voyaged = "pf_voyaged"
    static let standaloneURL = "pf_standalone_url"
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

struct BasketBundle {
    let harvest: [String: String]
    let breadcrumbs: [String: String]
    let ripeURL: String?
    let ripeMode: String?
    let pristine: Bool
    let consentBlessed: Bool
    let consentDeclined: Bool
    let consentTouched: Date?
}

// MARK: - Saga Outcomes

enum SagaOutcome {
    case awaiting
    case askConsent
    case driftToWeb
    case driftToMain
}

struct PickFallErrors: OptionSet, Error {
    let rawValue: Int
    
    static let noHarvest          = PickFallErrors(rawValue: 1 << 0)
    static let verificationFell   = PickFallErrors(rawValue: 1 << 1)
    static let basketRejected     = PickFallErrors(rawValue: 1 << 2)
    static let payloadCorrupt     = PickFallErrors(rawValue: 1 << 3)
    static let wireBroken         = PickFallErrors(rawValue: 1 << 4)
    static let throttled          = PickFallErrors(rawValue: 1 << 5)
    static let watchExpired       = PickFallErrors(rawValue: 1 << 6)
    static let storageDamaged     = PickFallErrors(rawValue: 1 << 7)
    
    var firstName: String {
        if contains(.noHarvest) { return "noHarvest" }
        if contains(.verificationFell) { return "verificationFell" }
        if contains(.basketRejected) { return "basketRejected" }
        if contains(.payloadCorrupt) { return "payloadCorrupt" }
        if contains(.wireBroken) { return "wireBroken" }
        if contains(.throttled) { return "throttled" }
        if contains(.watchExpired) { return "watchExpired" }
        if contains(.storageDamaged) { return "storageDamaged" }
        return "unknown"
    }
}
