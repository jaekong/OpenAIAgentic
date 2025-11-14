import Foundation
import Testing
import JSONSchema
import JSONSchemaBuilder
@testable import OpenAIAgentic

@Schemable
public struct WeatherRequest: FunctionValue {
    var city: String
}

@Schemable
public struct WeatherResponse: Codable, Sendable {
    var type: String = "clear"
    var celciusTemp: Double = 16
}

/// Returns current weather information of provided location.
@FnTool
public func weather(_ request: WeatherRequest, _ context: Chat) -> WeatherResponse {
    print(request)
    return WeatherResponse()
}

@Test @MainActor func weather() async throws {
    let chat = Chat {
        #tool(weather)
    }
    
    try await chat.getResponse(for: "오늘 서울 날씨 어때?")
    
    print(chat.transcript)
}
