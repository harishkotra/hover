import Foundation

enum ActionDefinition: Identifiable, Equatable {
    case preset(HoverActionPreset)
    case custom(CustomAction)

    var id: String {
        switch self {
        case .preset(let preset):
            "preset.\(preset.rawValue)"
        case .custom(let action):
            "custom.\(action.id.uuidString)"
        }
    }

    var title: String {
        switch self {
        case .preset(let preset):
            preset.title
        case .custom(let action):
            action.name
        }
    }

    var systemImage: String {
        switch self {
        case .preset(let preset):
            preset.systemImage
        case .custom(let action):
            action.icon
        }
    }
}

struct CustomAction: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var prompt: String
    var icon: String
    var sortOrder: Int

    init(
        id: UUID = UUID(),
        name: String,
        prompt: String,
        icon: String = "sparkles",
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.prompt = prompt
        self.icon = icon
        self.sortOrder = sortOrder
    }
}

extension CustomAction {
    static let availableIcons: [(name: String, symbol: String)] = [
        ("Sparkles", "sparkles"),
        ("Wand", "wand.and.stars"),
        ("Pencil", "pencil"),
        ("Compose", "square.and.pencil"),
        ("Quote", "text.quote"),
        ("List", "list.bullet"),
        ("Code", "number"),
        ("Document", "doc.text"),
        ("Envelope", "envelope"),
        ("Chat", "character.bubble"),
        ("Magnifier", "magnifyingglass"),
        ("Eye", "eye"),
        ("Checkmark", "checkmark.seal"),
        ("Flag", "flag"),
        ("Star", "star"),
        ("Clock", "clock"),
        ("Link", "link"),
        ("Person", "person"),
        ("Translate", "translate"),
        ("Branch", "arrow.triangle.branch"),
    ]
}
