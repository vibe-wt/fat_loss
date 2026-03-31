import Foundation
import SwiftData

@Model
final class ChatMessage {
    var id: String
    var roleRaw: String
    var content: String
    var timestamp: Date

    var role: ChatRole {
        get { ChatRole(rawValue: roleRaw) ?? .user }
        set { roleRaw = newValue.rawValue }
    }

    var isUser: Bool { role == .user }

    init(role: ChatRole, content: String) {
        self.id = UUID().uuidString
        self.roleRaw = role.rawValue
        self.content = content
        self.timestamp = Date()
    }
}

enum ChatRole: String, Codable {
    case system = "system"
    case user = "user"
    case assistant = "assistant"
}
