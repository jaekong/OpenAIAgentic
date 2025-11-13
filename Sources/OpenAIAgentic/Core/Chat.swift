import Foundation
import OpenAI
import JSONSchemaBuilder
import SwiftUI

@Observable
public final class Chat: Sendable, Equatable, @MainActor Hashable {
    public static func == (lhs: Chat, rhs: Chat) -> Bool {
        lhs.hashValue == rhs.hashValue
    }
    
    @MainActor public func hash(into hasher: inout Hasher) {
        hasher.combine(self.model)
        hasher.combine(self.availableTools.map { $0.hashValue })
        hasher.combine(self.transcript.map {
            $0.hashValue
        })
    }
    
    public let model: String = "gpt-5-mini"
    public let availableTools: [any FunctionProtocol]
    public let isToolRequired: Bool
    @MainActor public var transcript: [any ConversationItem]
    
    @MainActor public init(messages: [any ConversationItem] = [], availableTools: [any FunctionProtocol]? = nil, isToolRequired: Bool = false) {
        self.transcript = messages
        self.isToolRequired = isToolRequired
        
        if let availableTools {
            self.availableTools = availableTools
        } else {
            self.availableTools = Array(FunctionRegistry.tools.values)
        }
    }
    
    @MainActor public var lastImage: Message? {
        let imageMessage = self.transcript.last {
            guard let message = $0 as? Message else { return false }
            switch message.content {
            case .image:
                return (message.role == .user)
            default:
                return false
            }
        }
        guard let imageMessage else { return nil }
        return (imageMessage as? Message)
//        guard
//            let content = (imageMessage as? Message)?.content,
//            case .image(let data) = content else {
//            return nil
//        }
//        return data
    }
    
//    @MainActor public func addMessage(_ item: any ConversationItem) {
//        switch item {
//        case is Message:
//            transcript.append(item)
//        default:
//            return
//        }
//    }
}

public extension Chat {
    @MainActor var asOpenAIItems: [InputItem] {
        transcript.map {
            $0.asOpenAIMessage
        }
    }
}

public extension [any ConversationItem] {
    var messages: [Message] {
        self.compactMap {
            $0 as? Message
        }
    }
}
