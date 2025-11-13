import Foundation
import OpenAI

public extension Chat {
    static let developerPrompt = "# Juice: 0 !important"
    @MainActor func openAIQuery() -> CreateModelResponseQuery {
        let toolChoice: Components.Schemas.ToolChoiceOptions = self.isToolRequired ? .required : .auto
        
        return .init(
            input: .inputItemList(
                [.inputMessage(EasyInputMessage(role: .developer, content: .textInput(Self.developerPrompt)))] +
                self.asOpenAIItems
            ),
            model: self.model,
            toolChoice: .ToolChoiceOptions(toolChoice),
            tools: self.availableTools.asOpenAITools
        )
    }
    
    @MainActor func openAIQuery(for transcript: [any ConversationItem]) -> CreateModelResponseQuery {
        let toolChoice: Components.Schemas.ToolChoiceOptions = self.isToolRequired ? .required : .auto
        
        let inputItems = transcript.map {
            $0.asOpenAIMessage
        }
        return .init(
            input: .inputItemList(
                [.inputMessage(EasyInputMessage(role: .developer, content: .textInput(Self.developerPrompt)))] +
                inputItems
            ),
            model: self.model,
//            reasoning: CreateModelResponseQuery.Schemas.Reasoning.init(effort: .low),
            toolChoice: .ToolChoiceOptions(toolChoice),
            tools: self.availableTools.asOpenAITools
        )
    }
    
    @MainActor func send(message: Message) async throws {
        self.transcript.append(message)
        let response = try await OpenAI.shared.responses.createResponse(query: self.openAIQuery())
        try await self.addModelOutputs(response.output)
    }
    
    @MainActor func send() async throws {
        let response = try await OpenAI.shared.responses.createResponse(query: self.openAIQuery())
        try await self.addModelOutputs(response.output)
    }
}

internal extension Chat {
    @MainActor func addModelOutputs(_ items: [OutputItem]) async throws {
//        for item in items {
//            try await addModelOutput(item)
//        }
        
        var resolved = items.compactMap { try? resolveOutput($0) }
        if resolved.unresolvedFunctionCalls.isEmpty {
            withMutation(keyPath: \.transcript) {
                self.transcript.append(contentsOf: resolved)
            }
            return
        }
        
        repeat {
            let calls = resolved.unresolvedFunctionCalls
            
            for call in calls {
                let message = try await call.resolve(in: self)
                resolved.append(message)
            }
            
            let query = openAIQuery(for: self.transcript + resolved)
//            print(query)
            let response: ResponseObject = try await OpenAI.shared.responses.createResponse(query: query)
            let resolvedThisIteration = response.output.compactMap { try? resolveOutput($0) }
            
            resolved.append(contentsOf: resolvedThisIteration)
        } while (!resolved.unresolvedFunctionCalls.isEmpty)
        
        withMutation(keyPath: \.transcript) {
            self.transcript.append(contentsOf: resolved)
        }
        
//        try await self.send()
    }
    
    @MainActor func resolveOutput(_ item: OutputItem) throws -> (any ConversationItem)? {
        switch item {
        case .outputMessage(let outputMessage):
//            let texts = outputMessage.content.compactMap {
//                if case .OutputTextContent(let text) = $0 {
//                    return text.text
//                } else { return nil }
//            }
            let message = AssistantOutput(from: outputMessage)
            
            return message
        case .functionToolCall(let functionToolCall):
            return FunctionRequest(from: functionToolCall)
//        case .reasoning(let reasoning):
//            return ReasoningOutput(from: reasoning)
        default: return nil

//        default: throw ChatResolveError.notSupportedOutput
        }
    }
    
    @MainActor func addModelOutput(_ item: OutputItem) async throws {
        switch item {
        case .outputMessage(let outputMessage):
            let texts = outputMessage.content.compactMap {
                if case .OutputTextContent(let text) = $0 {
                    return text.text
                } else { return nil }
            }
            
//            let message = Message(
//                role: .assistant,
//                content: .text(texts.joined(separator: "\n\n"))
//            )
            let message = AssistantOutput(from: outputMessage)
            
            withMutation(keyPath: \.transcript) {
                self.transcript.append(message)
            }
        case .functionToolCall(let functionToolCall):
            withMutation(keyPath: \.transcript) {
                self.transcript.append(
                    FunctionRequest(from: functionToolCall)
                )
            }
            
            let message = try await functionToolCall.resolve(in: self)
            
            withMutation(keyPath: \.transcript) {
                self.transcript.append(message)
            }
            let query = self.openAIQuery()
//            print(try? query.input.jsonText)
            let response: ResponseObject = try await OpenAI.shared.responses.createResponse(query: query)
            try await addModelOutputs(response.output)
        case .reasoning(let reasoning):
            withMutation(keyPath: \.transcript) {
                self.transcript.append(
                    ReasoningOutput(from: reasoning)
                )
            }
        default: return
        }
    }
}

extension [OutputItem] {
    @MainActor mutating func resolve() async throws {
        
    }
}

extension OutputItem {
    @MainActor func resolve(in context: Chat) async throws -> FunctionResult? {
        if case .functionToolCall(let functionToolCall) = self {
            return try await functionToolCall.resolve(in: context)
        } else {
            return nil
        }
    }
}

fileprivate extension Encodable {
    var jsonText: String {
        get throws {
            let encoder = JSONEncoder()
            let data = try encoder.encode(self)
            encoder.dateEncodingStrategy = .iso8601
            guard let string = String(data: data, encoding: .utf8) else {
                throw FunctionCallError.encodingFailed
            }
            return string
        }
    }
}

public enum ChatResolveError: Error {
    case notSupportedOutput
}

extension [any ConversationItem] {
    var functionCalls: [FunctionRequest] {
        self.compactMap { $0 as? FunctionRequest }
    }
    
    var unresolvedFunctionCalls: [FunctionRequest] {
        functionCalls.filter { req in
            !self.contains { item in
                guard let result = item as? FunctionResult else { return false }
                return result.callID == req.callID
            }
        }
    }
}
