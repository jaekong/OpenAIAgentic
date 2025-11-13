import Foundation
import OpenAI

@attached(peer, names: prefixed(`$`))
public macro FnTool(name: String? = nil, description: String? = nil, loadingMessage: String? = nil) = #externalMacro(module: "OpenAIFunctionMacroImplementation", type: "OpenAIFunctionMacro")

@freestanding(expression)
public macro tool<Input, Output>(_ function: (Input, Chat) async throws -> Output) -> any FunctionProtocol = #externalMacro(module: "OpenAIFunctionMacroImplementation", type: "OpenAIFunctionLookupMacro")

@freestanding(declaration)
public macro register(_ name: String) = #externalMacro(module: "OpenAIFunctionMacroImplementation", type: "OpenAIFunctionRegistryMacro")
