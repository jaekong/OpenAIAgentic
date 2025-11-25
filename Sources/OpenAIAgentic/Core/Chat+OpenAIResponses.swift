import Foundation
import OpenAI

@MainActor public extension Chat {
    func openAIQuery() -> CreateModelResponseQuery {
        let toolChoice: Components.Schemas.ToolChoiceOptions = self.isToolRequired ? .required : .auto
        
        let inputList: [InputItem]
        
        if let systemPrompt {
            let message = EasyInputMessage(role: .system, content: .textInput(systemPrompt()))
            inputList = [.inputMessage(message)] + self.openAITranscript
        } else {
            inputList = self.openAITranscript
        }
        
        return CreateModelResponseQuery(
            input: .inputItemList(inputList),
            model: self.model,
            parallelToolCalls: true,
            reasoning: CreateModelResponseQuery.Schemas.Reasoning(effort: .low, summary: .none),
            toolChoice: .ToolChoiceOptions(toolChoice),
            tools: availableTools.asOpenAITools,
        )
    }
    
    var unresolvedFunctionCalls: [Components.Schemas.FunctionToolCall] {
        self.openAITranscript.unresolvedFunctionCalls
    }
    
    func getResponse(for message: Message) async throws {
        self.openAITranscript.append(message.asOpenAIMessage)
        self.transcript.append(message)
        try await self.getResponse()
    }
    
    func getResponse() async throws {
        let openAIAPI = await OpenAIAPI.shared.openAI
        while true {
            let response = try await openAIAPI.responses.createResponse(query: self.openAIQuery())
            
            let converted = response.output.compactMap { try? convertOutput($0) }
            
            let convertedOpenAI = converted.map(\.0)
            
            if (self.openAITranscript + convertedOpenAI).unresolvedFunctionCalls.isEmpty {
                
                withMutation(keyPath: \.openAITranscript) {
                    self.openAITranscript.append(contentsOf: convertedOpenAI)
                }
                
                let resolvedMessage = converted.compactMap(\.1)
                
                withMutation(keyPath: \.transcript) {
                    self.transcript.append(contentsOf: resolvedMessage)
                }
                break
            }
            
            var resolvedCall: [FunctionResult] = []
            
            for call in (self.openAITranscript + convertedOpenAI).unresolvedFunctionCalls {
                resolvedCall.append(
                    try await call.resolve(in: self)
                )
            }
            
            let resolvedMessage = converted.compactMap(\.1) + resolvedCall
            
            withMutation(keyPath: \.openAITranscript) {
                self.openAITranscript.append(contentsOf: convertedOpenAI + resolvedCall.map(\.asOpenAIMessage))
            }
            
            withMutation(keyPath: \.transcript) {
                self.transcript.append(contentsOf: resolvedMessage)
            }
        }
    }
    
    func convertOutput(_ output: OutputItem) throws -> (InputItem, (any ConversationItem)?) {
        switch output {
            case .outputMessage(let outputMessage):
            (.item(.outputMessage(outputMessage)), outputMessage.asMessage)
            case .fileSearchToolCall(let fileSearchToolCall):
            (.item(.fileSearchToolCall(fileSearchToolCall)), nil)
            case .functionToolCall(let functionToolCall):
            (.item(.functionToolCall(functionToolCall)), nil)
            case .webSearchToolCall(let webSearchToolCall):
            (.item(.webSearchToolCall(webSearchToolCall)), nil)
            case .computerToolCall(let computerToolCall):
            (.item(.computerToolCall(computerToolCall)), nil)
            case .reasoning(let reasoningItem):
            (.item(.reasoningItem(reasoningItem)), nil)
            case .imageGenerationCall(let imageGenToolCall):
            (.item(.imageGenToolCall(imageGenToolCall)), nil)
            case .codeInterpreterToolCall(let codeInterpreterToolCall):
            (.item(.codeInterpreterToolCall(codeInterpreterToolCall)), nil)
            case .localShellCall(let localShellToolCall):
            (.item(.localShellToolCall(localShellToolCall)), nil)
            case .mcpToolCall(let mcpToolCall):
            (.item(.mcpToolCall(mcpToolCall)), nil)
            case .mcpListTools(let mcpListTools):
            (.item(.mcpListTools(mcpListTools)), nil)
            case .mcpApprovalRequest(let mcpApprovalRequest):
            (.item(.mcpApprovalRequest(mcpApprovalRequest)), nil)
        }
        
//        return .item(item)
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

extension [InputItem] {
    var functionCalls: [Components.Schemas.FunctionToolCall] {
        self.compactMap {
            guard case .item(let item) = $0 else { return nil }
            if case .functionToolCall(let call) = item {
                return call
            } else { return nil }
        }
    }
    
    var unresolvedFunctionCalls: [Components.Schemas.FunctionToolCall] {
        functionCalls.filter { call in
            !self.contains {
                guard case .item(let item) = $0 else { return false }
                guard case .functionCallOutputItemParam(let output) = item else { return false }
                return output.callId == call.callId
            }
        }
    }
}

extension Components.Schemas.OutputMessage {
    var asMessage: Message {
        let text = self.content.compactMap { (item) -> String? in
            switch item {
                case .OutputTextContent(let text): return text.text
                default: return nil
            }
        }.joined(separator: "\n")
        
        return Message(role: .assistant, content: .text(text))
    }
}
