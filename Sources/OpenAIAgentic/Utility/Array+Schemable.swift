import Foundation
import JSONSchemaBuilder

extension Array: @retroactive Schemable where Element: Schemable {
    public static var schema: some JSONSchemaComponent {
        JSONArray {
            Element.schema
        }
    }
}

extension Array: FunctionValue where Element: FunctionValue {}

//extension Dictionary: FunctionValue where Key == String, Value: FunctionValue {
//    public static var schema: some JSONSchemaComponent {
//        JSONObject {
//            JSONProper
//        }
//    }
//}
