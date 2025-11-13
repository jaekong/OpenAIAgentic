import Foundation
import JSONSchemaBuilder

extension Date: @retroactive Schemable {
    @JSONSchemaBuilder public static var schema: some JSONSchemaComponent {
        JSONString()
    }
}
