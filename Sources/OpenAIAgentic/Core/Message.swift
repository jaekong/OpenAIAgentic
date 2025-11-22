import Foundation
import OpenAI

public protocol ConversationItem:
    Codable,
    OpenAIResponseInputConvertible,
    Sendable,
    Identifiable,
    Hashable,
    Equatable where ID == String
{
    var role: Role { get set }
}

public extension [any ConversationItem] {
    var messages: [Message] {
        self.compactMap { $0 as? Message }
    }
}

public struct Message: ConversationItem {
    public let id = UUID().uuidString
    public var role: Role
    public let content: MessageContent
    
    public init(role: Role, content: MessageContent) {
        self.role = role
        self.content = content
    }
    
    public static func user(_ content: MessageContent) -> Self {
        Self.init(role: .user, content: content)
    }
    
    public static func system(_ content: MessageContent) -> Self {
        Self.init(role: .system, content: content)
    }
    
    public static func assistant(_ content: MessageContent) -> Self {
        Self.init(role: .assistant, content: content)
    }
    
    enum CodingKeys: CodingKey {
        case role
        case content
    }
}

public enum Role: String, Codable, Sendable {
    case system
    case developer
    case user
    case assistant
    case tool
}

public enum MessageContent: Codable, Sendable, CustomStringConvertible, Hashable, Equatable {
    case text(String)
    case image(Data)
    indirect case array([MessageContent])
    
    public var description: String {
        switch self {
        case .text(let content): content
        case .image(let data): "Image Data (\(data.count) bytes)"
        case .array(let members): "[\(members.map { $0.description }.joined(separator: ", "))]"
        }
    }
}

public extension MessageContent {
    var imageData: Data? {
        if case .image(let data) = self {
            return data
        } else if case .array(let array) = self {
            return array.compactMap { $0.imageData }.last
        } else {
            return nil
        }
    }
}
