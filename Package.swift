// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "OpenAIAgentic",
    platforms: [.macOS(.v15), .iOS(.v18)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "OpenAIAgentic",
            targets: ["OpenAIAgentic"]
        ),
    ],
    dependencies: [
//        .package(url: "https://github.com/apple/swift-collections", from: "1.2.1"),
//        .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.7.2"),
        .package(url: "https://github.com/MacPaw/OpenAI.git", from: "0.4.0"),
//        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.6.1"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "602.0.0-latest"),
        .package(url: "https://github.com/ajevans99/swift-json-schema.git", from: "0.9.1"),
    ],
    targets: [
        .target(
            name: "OpenAIAgentic",
            dependencies: [
                .product(name: "OpenAI",  package: "OpenAI"),
                .product(name: "JSONSchemaBuilder", package: "swift-json-schema"),
                .target(name: "OpenAIFunctionMacroImplementation"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax")
            ]
        ),
        .macro(
            name: "OpenAIFunctionMacroImplementation",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax")
            ],
        ),
        .testTarget(
            name: "OpenAIAgenticTests",
            dependencies: ["OpenAIAgentic"],
            resources: [
//                .process("Resources")
            ]
        ),

    ]
)
