import Foundation
import OpenAI
import JSONSchemaBuilder

public struct FunctionRequest: ConversationItem {
    public var id: String {
        self.callID + "_request"
    }
    
    public var role: Role = .assistant
    public let name: String
    public let callID: String
    public let arguments: String
    
    public init(from request: Components.Schemas.FunctionToolCall) {
        self.name = request.name
        self.callID = request.callId
        self.arguments = request.arguments
    }
    
    public var asOpenAIMessage: InputItem {
        InputItem.item(
            .functionToolCall(
                Components.Schemas.FunctionToolCall.init(_type: Components.Schemas.FunctionToolCall._TypePayload.functionCall, callId: self.callID, name: self.name, arguments: self.arguments)
            )
        )
    }
}

public struct FunctionResult: ConversationItem {
    public var id: String {
        self.callID + "_result"
    }
    
    public var role: Role = .tool
    public let callID: String
    public let result: String
    
    public var asOpenAIMessage: InputItem {
        InputItem.item(
            .functionCallOutputItemParam(
                .init(
                    callId: callID,
                    _type: .functionCallOutput,
                    output: result
                )
            )
        )
    }
}


public enum FunctionCallError: Error {
    case encodingFailed
    case incorrectInput
    case noMatchingFunction
}
