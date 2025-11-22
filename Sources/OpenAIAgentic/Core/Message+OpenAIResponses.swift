import Foundation
import OpenAI
import JSONSchemaBuilder

public typealias OpenAIMessage = EasyInputMessage
public typealias OpenAIRole = EasyInputMessage.RolePayload

public protocol OpenAIResponseInputConvertible {
    var asOpenAIMessage: InputItem { get }
}

public extension Role {
    var asOpenAIRole: OpenAIRole {
        switch self {
        case .system: .system
        case .developer: .developer
        case .user: .user
        case .assistant: .assistant
        case .tool: .system
        }
    }
}

public extension OpenAIRole {
    var asRole: Role {
        switch self {
            case .user: .user
            case .assistant: .assistant
            case .system: .system
            case .developer: .developer
        }
    }
}

extension MessageContent {
    fileprivate var openAIInputContent: [InputContent] {
        switch self {
        case .text(let string): [InputContent.inputText(Components.Schemas.InputTextContent(_type: .inputText, text: string))]
        case .image(let data):
            [InputContent.inputImage(.init(imageData: data, detail: .auto))]
        case .array(let contents):
            contents.flatMap { $0.openAIInputContent }
        }
    }
}

extension Message: OpenAIResponseInputConvertible {
    public var asOpenAIMessage: InputItem {
        return .inputMessage(
            EasyInputMessage(
                role: self.role.asOpenAIRole,
                content: .inputItemContentList(self.content.openAIInputContent)
            )
        )
    }
}

extension FunctionResult: OpenAIResponseInputConvertible {}

public extension Collection where Element: ConversationItem {
    var asOpenAIMessages: [InputItem] {
        return self.map {
            return $0.asOpenAIMessage
        }
    }
    
    func getResponse<T: Schemable>(model: Model = Model.gpt5_mini, outputType: (T.Type)? = nil, outputSchemaName: String = "Output") async throws -> ResponseObject {
        let query: CreateModelResponseQuery
        let openAIAPI = await OpenAIAPI.shared.openAI
        
        if let outputType {
            let schema = JSONSchemaDefinition.jsonSchema(outputType.openAISchema)
            
            let textOptions = CreateModelResponseQuery.TextResponseConfigurationOptions.jsonSchema(.init(name: outputSchemaName, schema: schema, description: nil, strict: true))
            query = CreateModelResponseQuery(input: .inputItemList(self.asOpenAIMessages), model: model, text: textOptions)
        } else {
            query = CreateModelResponseQuery(input: .inputItemList(self.asOpenAIMessages), model: model)
        }
        
        return try await openAIAPI.responses.createResponse(query: query)
    }
    
    func getResponse(model: Model = Model.gpt5_mini) async throws -> ResponseObject {
        let openAIAPI = await OpenAIAPI.shared.openAI
        let query = CreateModelResponseQuery(input: .inputItemList(self.asOpenAIMessages), model: model)
        return try await openAIAPI.responses.createResponse(query: query)
    }
}

public extension [any ConversationItem] {
    var asOpenAIMessages: [InputItem] {
        return self.map {
            return $0.asOpenAIMessage
        }
    }
    
    func getResponse<T: Schemable>(model: Model = Model.gpt5_mini, outputType: (T.Type)?, outputSchemaName: String = "Output") async throws -> ResponseObject {
        let openAIAPI = await OpenAIAPI.shared.openAI
        let query: CreateModelResponseQuery
        
        if let outputType {
            let schema = JSONSchemaDefinition.jsonSchema(outputType.openAISchema)
            
            let textOptions = CreateModelResponseQuery.TextResponseConfigurationOptions.jsonSchema(.init(name: outputSchemaName, schema: schema, description: nil, strict: true))
            query = CreateModelResponseQuery(input: .inputItemList(self.asOpenAIMessages), model: model)
        } else {
            query = CreateModelResponseQuery(input: .inputItemList(self.asOpenAIMessages), model: model)
        }
        
        return try await openAIAPI.responses.createResponse(query: query)
    }
}
