import Foundation
import OpenAI
import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import JSONSchemaBuilder

public protocol FunctionProtocol: Sendable, Hashable, Equatable {
    associatedtype Input: FunctionValue
    associatedtype Output: Codable, Sendable
    
    var name: String { get }
    var description: String? { get }
    var function: @Sendable (Input, Chat) async throws -> Output { get }
    
    var asOpenAITool: FunctionTool { get }
    
    func callAsFunction(_ input: Input, context: Chat, callID: String) async throws -> FunctionResult
    func callAsFunction(_ input: String, context: Chat, callID: String) async throws -> FunctionResult
    
    func resolveRequest(_ input: FunctionRequest, context: Chat, callID: String) async throws -> FunctionResult
    func resolveRequest(_ input: OutputItem.Schemas.FunctionToolCall, context: Chat, callID: String) async throws -> FunctionResult
}

public protocol FunctionValue: Schemable, Codable, Sendable {}

public extension FunctionValue {
    init(from jsonData: Data) throws {
        let decoder = JSONDecoder()
        self = try decoder.decode(Self.self, from: jsonData)
    }
}

public final class Function<Input: FunctionValue, Output: Codable & Sendable>: Sendable, FunctionProtocol {
    public let name: String
    public let description: String?
    public let loadingMessage: String?
    public let function: @Sendable (Input, Chat) async throws -> Output
    
    public init(
        name: String,
        description: String?,
        loadingMessage: String?,
        function: @Sendable @escaping (Input, Chat) async throws -> Output
    ) {
        self.name = name
        self.description = description
        self.loadingMessage = loadingMessage
        self.function = function
        
        Task(priority: TaskPriority.high) { @MainActor in
            FunctionRegistry.register(self)
        }
    }
    
    public func callAsFunction(_ input: Input, context: Chat, callID: String) async throws -> FunctionResult {
//        do {
            let result = try await function(input, context)
            return FunctionResult(
                callID: callID,
                result: try! result.jsonText
            )
//        } catch {
//            return FunctionResult(callID: callID, result: error.localizedDescription)
//        }
    }
    
    public func callAsFunction(_ input: any FunctionValue, context: Chat, callID: String) async throws -> FunctionResult {
        guard let resolvedInput = input as? Input else {
            throw FunctionCallError.incorrectInput
        }
        let result = try await function(resolvedInput, context)
        return FunctionResult(
            callID: callID,
            result: try! result.jsonText
        )
    }
    
    public func callAsFunction(_ input: String, context: Chat, callID: String) async throws -> FunctionResult {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom({ decoder in
            let string = try decoder.singleValueContainer().decode(String.self)
            return try Date(string.uppercased(), strategy: .iso8601)
        })
        guard let data = input.data(using: .utf8),
            let resolvedInput = try? decoder.decode(Input.self, from: data) else {
            throw FunctionCallError.incorrectInput
        }
        
        return try await callAsFunction(resolvedInput, context: context, callID: callID)
    }
    
    public func resolveRequest(_ input: FunctionRequest, context: Chat, callID: String) async throws -> FunctionResult {
        return try await self(input.arguments, context: context, callID: callID)
    }
    
    public func resolveRequest(_ input: OutputItem.Schemas.FunctionToolCall, context: Chat, callID: String) async throws -> FunctionResult {
        return try await self(input.arguments, context: context, callID: callID)
    }
    
    public var asOpenAITool: FunctionTool {
        FunctionTool(
            name: self.name,
            description: self.description,
            parameters: Input.openAISchema,
            strict: true
        )
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(self.name)
        hasher.combine(self.description)
        hasher.combine(self.loadingMessage)
        hasher.combine(self.asOpenAITool)
    }
    
    public static func ==(lhs: Function<Input, Output>, rhs: Function<Input, Output>) -> Bool {
        return lhs.hashValue == rhs.hashValue
    }
}

extension [any FunctionProtocol] {
    var asOpenAITools: [Tool] {
        self.map { .functionTool($0.asOpenAITool) }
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


@MainActor
public enum FunctionRegistry {
    public private(set) static var tools: [String: any FunctionProtocol] = [:]
    
    public static func register(_ tool: any FunctionProtocol) {
        tools[tool.name] = tool
    }
    
//    public static subscript(dynamicMember name: String) -> (any FunctionProtocol)? {
//        return tools[name]
//    }
}
