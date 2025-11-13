import Foundation
import JSONSchemaBuilder

extension String: @retroactive Schemable {
    public static var schema: some JSONSchemaComponent {
        JSONString()
    }
}
extension String: FunctionValue {}
