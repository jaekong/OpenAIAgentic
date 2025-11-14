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
    
    @MainActor public var lastImage: Message? {
        transcript
            .compactMap { $0 as? Message }
            .last {
                if case .image = $0.content { true }
                else { false }
            }
    }
    
    @MainActor init(transcript: [any ConversationItem] = [], tools: [any FunctionProtocol] = []) {
        self.availableTools = tools
        self.isToolRequired = false
        self.transcript = transcript
        self.openAITranscript = transcript.map { $0.asOpenAIMessage }
    }
}

extension EasyInputMessage.ContentPayload {
    var text: String? {
        if case .textInput(let string) = self {
            return string
        } else { return nil }
    }
}
