import Foundation
import OpenAI

public extension FunctionRequest {
    @MainActor func resolve(in context: Chat) async throws -> FunctionResult {
        guard let requestedTool = FunctionRegistry.tools[self.name] else {
            throw FunctionCallError.noMatchingFunction
        }
        
        return try await requestedTool.resolveRequest(self, context: context, callID: self.callID)
    }
}

public extension OutputItem.Schemas.FunctionToolCall {
    @MainActor func _resolve(in context: Chat) async throws -> Components.Schemas.Item {
        guard let requestedTool = FunctionRegistry.tools[self.name] else {
            throw FunctionCallError.noMatchingFunction
        }
        
        print("Requested Tool: \(requestedTool.name)")
        print("Request: \(self.arguments)")
        
        let result = try await requestedTool.resolveRequest(self, context: context, callID: self.callId)
        
        return .functionCallOutputItemParam(
                .init(
                    callId: result.callID,
                    _type: .functionCallOutput,
                    output: result.result
                )
            )
    }
    
    @MainActor func resolve(in context: Chat) async throws -> FunctionResult {
        guard let requestedTool = FunctionRegistry.tools[self.name] else {
            throw FunctionCallError.noMatchingFunction
        }
        
        print("Requested Tool: \(requestedTool.name)")
        print("Request: \(self.arguments)")
        
        let result = try await requestedTool.resolveRequest(self, context: context, callID: self.callId)
        return result
        
//        return .functionCallOutputItemParam(
//                .init(
//                    callId: result.callID,
//                    _type: .functionCallOutput,
//                    output: result.result
//                )
//            )
    }
}

//public extension OpenAI {
//    @MainActor static var shared = OpenAI(apiToken: ProcessInfo.processInfo.environment["OPENAI_API_KEY"]!)
//    
//    @MainActor static func setup(apiKey: String) {
//        shared = OpenAI(apiToken: apiKey)
//    }
//}

public actor OpenAIAPI {
    static public let shared: OpenAIAPI = OpenAIAPI()
    
    private var apiKey: String = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] ?? ""
    
    public func setup(apiKey: String) {
        self.apiKey = apiKey
    }
    
    public var openAI: OpenAI {
        OpenAI(apiToken: self.apiKey)
    }
}
