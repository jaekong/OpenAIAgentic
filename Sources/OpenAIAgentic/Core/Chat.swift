import Foundation
import OpenAI
import JSONSchemaBuilder
import SwiftUI

@Observable
public final class Chat: Sendable {
    public let model: Model = .gpt5_mini
    public let availableTools: [any FunctionProtocol]
    public let isToolRequired: Bool
    @MainActor internal var openAITranscript: [InputItem]
    @MainActor public var transcript: [any ConversationItem]
    
    @MainActor public var systemPrompt: (@MainActor () -> String)? = nil
    
    @MainActor public var lastImage: Data? {
        transcript
            .messages.compactMap { $0.content.imageData }.last
//            .compactMap { $0 as? Message }
//            .last {
//                if case .image = $0.content { true }
//                else { false }
//            }
    }
    
    @MainActor init(transcript: [any ConversationItem] = [], tools: [any FunctionProtocol] = []) {
        self.availableTools = tools
        self.isToolRequired = false
        self.transcript = transcript
        self.openAITranscript = transcript.map { $0.asOpenAIMessage }
    }
}

extension Chat: Equatable, @MainActor Hashable {
    public static func == (lhs: Chat, rhs: Chat) -> Bool {
        lhs.hashValue == rhs.hashValue
    }
    
    @MainActor public func hash(into hasher: inout Hasher) {
        hasher.combine(model)
        hasher.combine(isToolRequired)
        for tool in availableTools {
            hasher.combine(tool)
        }
        for item in transcript {
            hasher.combine(item)
        }
        for item in openAITranscript {
            hasher.combine(item)
        }
    }
    
    
}

extension EasyInputMessage.ContentPayload {
    var text: String? {
        if case .textInput(let string) = self {
            return string
        } else { return nil }
    }
}
