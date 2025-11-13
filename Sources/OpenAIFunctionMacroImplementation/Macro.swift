import Foundation
import SwiftCompilerPlugin
import SwiftSyntax
import SwiftDiagnostics
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension String: @retroactive Error {}

public struct OpenAIFunctionMacro: PeerMacro {
    public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] {
        
        var description: any ExprSyntaxProtocol = NilLiteralExprSyntax()
        var loadingMessage: any ExprSyntaxProtocol = NilLiteralExprSyntax()
        
        let comments = (node.leadingTrivia.pieces + node.trailingTrivia.pieces).compactMap {
            guard case .docLineComment(let content) = $0 else {
                return nil as String?
            }
            return String(content.trimmingPrefix(/\/\/\/\s+/))
        }
        
        if !comments.isEmpty {
            description = StringLiteralExprSyntax(content: comments.joined(separator: "\n"))
        }
        
        guard
            let named = declaration.asProtocol(NamedDeclSyntax.self),
            named.syntaxNodeType == FunctionDeclSyntax.self
        else {
            throw OpenAIFunctionMacroError.notAFunction
        }
        
        var name = named.name.text
        
        if case .argumentList(let list) = node.arguments {
            let nameExpression = list.first(where: {
                guard let label = $0.label else { return false }
                return label.text == "name"
            })?.expression
            
            if
                let nameExpression,
                let nameLiteralValue = nameExpression.as(StringLiteralExprSyntax.self)?.representedLiteralValue
            {
                name = nameLiteralValue
            }
            
            let descriptionExpression = list.first { $0.label?.text == "description" }?.expression
            if let descriptionFromArgument = descriptionExpression?.as(StringLiteralExprSyntax.self) {
                description = descriptionFromArgument
            }
            
            let loadingMessageExpression = list.first { $0.label?.text == "loadingMessage" }?.expression
            if let loadingMessageFromArgument = descriptionExpression?.as(StringLiteralExprSyntax.self) {
                loadingMessage = loadingMessageFromArgument
            }
        }
        
        return [
            DeclSyntax(
                """
                public let $\(raw: name) = Function(name: \"\(raw: name)\", description: \(description), loadingMessage: \(loadingMessage), function: \(named.name))
                """
            )
        ]
    }
}

public struct OpenAIFunctionLookupMacro: ExpressionMacro {
    public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> ExprSyntax {
        
        guard let name = node.arguments.first?.expression else {
            throw OpenAIFunctionMacroError.noNameProvided
        }
        
        return ExprSyntax("$\(name)")
    }
}

public struct OpenAIFunctionRegistryMacro: DeclarationMacro {
//    public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> ExprSyntax {
//        
//        let name = "asdf"
//        
////        return ExprSyntax("""
////        extensioon FunctionRegistry {
////            static let _\(raw: name)Tool = \(raw: name)Tool.tool
////        }
////        """)
//    }
    
    public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> [DeclSyntax] {
        let name = "asdf"
        return [DeclSyntax(
            ExtensionDeclSyntax(extendedType: TypeSyntax("FunctionRegistry"), memberBlockBuilder: {
                DeclSyntax("public static let _\(raw: name)Tool = \(raw: name)Tool.tool")
            })
        )]
    }
}

public enum OpenAIFunctionMacroError: Error, CustomStringConvertible {
    case noNameProvided
    case notAFunction
    
    public var description: String {
        switch self {
        case .notAFunction: "@Tool can only be applied to functions."
        case .noNameProvided: "Missing name parameter."
        }
    }
}

@main
struct Plugin: CompilerPlugin {
    let providingMacros: [any Macro.Type] = [
        OpenAIFunctionMacro.self,
        OpenAIFunctionLookupMacro.self,
        OpenAIFunctionRegistryMacro.self
    ]
}
