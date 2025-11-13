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
    @MainActor func resolve(in context: Chat) async throws -> FunctionResult {
        guard let requestedTool = FunctionRegistry.tools[self.name] else {
            throw FunctionCallError.noMatchingFunction
        }
        
        print("Requested Tool: \(requestedTool.name)")
        print("Request: \(self.arguments)")
        
        return try await requestedTool.resolveRequest(self, context: context, callID: self.callId)
    }
}

public extension OpenAI {
    static let shared = OpenAI(apiToken: ProcessInfo.processInfo.environment["OPENAI_API_KEY"]!)
}
