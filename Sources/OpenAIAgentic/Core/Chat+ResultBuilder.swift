import Foundation

@resultBuilder
public struct ChatBuilder {
    public static func buildBlock(_ components: any ConversationItem...) -> [any ConversationItem] {
        return components
    }
    
    public static func buildBlock<Item: ConversationItem>(_ components: Item...) -> [any ConversationItem] {
        return components
    }
    
    public static func buildBlock(_ components: [any ConversationItem]...) -> [any ConversationItem] {
        return components.flatMap(\.self)
    }
    
    public static func buildBlock(_ components: [any ConvertibleToConversationItem]...) -> [any ConversationItem] {
        components.flatMap { $0.map { $0.conversationItem } }
    }
    
//    public static func buildBlock(_ components: String...) -> [any ConversationItem] {
//        components.map { Message(role: .user, content: .text($0)) }
//    }
    
    public static func buildBlock(_ components: MessageContent...) -> [any ConversationItem] {
        components.map { Message(role: .user, content: $0) }
    }
    
    public static func buildPartialBlock(first: [any ConversationItem]) -> [any ConversationItem] {
        first
    }
    
    public static func buildPartialBlock(first: any ConversationItem) -> [any ConversationItem] {
        [first]
    }
    
    public static func buildPartialBlock(accumulated: [any ConversationItem], next: [any ConversationItem]) -> [any ConversationItem] {
        accumulated + next
    }
    
    public static func buildPartialBlock(accumulated: [any ConversationItem], next: any ConversationItem) -> [any ConversationItem] {
        accumulated + [next]
    }
    
    public static func buildPartialBlock(first: String) -> [any ConversationItem] {
        [Message(role: .user, content: .text(first))]
    }
    
    public static func buildPartialBlock(accumulated: [any ConversationItem], next: String) -> [any ConversationItem] {
        accumulated + [Message(role: .user, content: .text(next))]
    }
}

@resultBuilder
public struct ToolListBuilder {
    public static func buildBlock(_ components: any FunctionProtocol...) -> [any FunctionProtocol] {
        components
    }
    
    public static func buildBlock(_ components: [any FunctionProtocol]...) -> [any FunctionProtocol] {
        components.flatMap(\.self)
    }
}

public protocol ConvertibleToConversationItem {
    var conversationItem: any ConversationItem { get }
}

//extension String: ConvertibleToConversationItem {
//    public var conversationItem: any ConversationItem {
//        Message(role: .user, content: .text(self))
//    }
//}

extension ConversationItem {
    var user: Self {
        var copy = self
        copy.role = .user
        return copy
    }
    
    var system: Self {
        var copy = self
        copy.role = .system
        return copy
    }
    
    var assistant: Self {
        var copy = self
        copy.role = .assistant
        return copy
    }
    
    var developer: Self {
        var copy = self
        copy.role = .developer
        return copy
    }
    
    var tool: Self {
        var copy = self
        copy.role = .tool
        return copy
    }
}

public func Image(_ data: Data) -> Message {
    Message(role: .user, content: .image(data))
}

extension Message: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.role = .user
        self.content = .text(value)
    }
}

public extension String {
    var user: Message {
        Message(role: .user, content: .text(self))
    }
    
    var system: Message {
        Message(role: .system, content: .text(self))
    }
    
    var assistant: Message {
        Message(role: .assistant, content: .text(self))
    }
}

extension Chat {
    @MainActor public convenience init(@ChatBuilder builder: () -> [any ConversationItem], @ToolListBuilder tools: () -> [any FunctionProtocol]) {
        self.init(transcript: builder(), tools: tools())
    }
    
    @MainActor public convenience init(@ChatBuilder builder: () -> [any ConversationItem]) {
        self.init(transcript: builder())
    }
    
    @MainActor public convenience init(@ToolListBuilder tools: () -> [any FunctionProtocol]) {
        self.init(tools: tools())
    }
}
