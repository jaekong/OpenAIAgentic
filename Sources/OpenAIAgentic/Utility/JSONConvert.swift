import Foundation
import OpenAI
import JSONSchema
import JSONSchemaBuilder

public extension Schemable {
    static var openAISchema: OpenAISchema {
        schemaObjectToOpenAIFormat(object: Self.schema.schemaValue.object!)
    }
}

public extension Schema {}

public extension JSONValue {
    var anyJSONDocument: AnyJSONDocument {
        switch self {
        case .string(let string):
            AnyJSONDocument(string)
        case .number(let double):
            AnyJSONDocument(Decimal(double))
        case .integer(let int):
            AnyJSONDocument(int)
        case .object(let dictionary):
            AnyJSONDocument(dictionary.mapValues {
                $0.anyJSONDocument
            })
        case .array(let array):
            AnyJSONDocument(array.map { $0.anyJSONDocument })
        case .boolean(let bool):
            AnyJSONDocument(bool)
        case .null:
            AnyJSONDocument(NullValue())
//            AnyJSONDocument()
        }
    }
    
//    var openAIJSONFields: [JSONSchemaField] {
//        self.map { (key: KeywordIdentifier, value: JSONValue) in
//            switch key {
//            case "type":
//                if let string = value.string {
//                    return JSONSchemaField.type(.types([string]))
//                } else if let array = value.array {
//                    return JSONSchemaField.type(.types(array.compactMap { $0.string } ))
//                } else { return .type(.types([]))}
//
//            case "required":
//                guard let array = value.array else { return .required([]) }
//                return .required(array.compactMap(\.string))
//            case "properties":
//                guard let dictionary = value.object else { return .properties([:]) }
//
//            }
//        }
//    }
}

func schemaObjectToOpenAIFormat(object: [KeywordIdentifier : JSONValue]) -> OpenAISchema {
    let mapped = object.compactMap { item -> JSONSchemaField in
        schemaFieldToOpenAIFormat(key: item.key, value: item.value)
    } + [.additionalProperties(.boolean(false))]
    
    return OpenAISchema(fields: mapped)
}

func schemaFieldToOpenAIFormat(key: KeywordIdentifier, value: JSONValue) -> JSONSchemaField {
    switch key {
    case "type":
        if let string = value.string {
            return JSONSchemaField.type(JSONSchemaInstanceType(from: string))
        } else if let array = value.array {
            return JSONSchemaField.type(.types(array.compactMap { $0.string } ))
        } else { return .type(.types([]))}
        
    case "required":
        guard let array = value.array else { return .required([]) }
        return .required(array.compactMap(\.string))
    case "properties":
        guard let dictionary = value.object else { return .properties([:]) }
        
        let mapped = dictionary.compactMap { item -> (String, OpenAISchema)? in
            guard let propSchema = item.value.object else { return nil }
            
//            return (item.key, OpenAISchema(fields: propSchema.map { schemaFieldToOpenAIFormat(key: $0.key, value: $0.value)}
//            ))
            return (item.key, schemaObjectToOpenAIFormat(object: propSchema))
        }
        
        let dict = Dictionary(uniqueKeysWithValues: mapped)
        return .properties(dict)
    case "default":
        return .defaultValue(value.anyJSONDocument)
    case "description":
        return .description(value.string ?? "")
    case "oneOf":
        fallthrough
    case "anyOf":
        guard let array = value.array else { return .oneOf([])}
        let mapped = array.compactMap { item -> (OpenAISchema?) in
            guard let subSchema = item.object else { return nil }
            return schemaObjectToOpenAIFormat(object: subSchema)
        }
        return .anyOf(mapped)
    case "const":
        return .const(value.anyJSONDocument)
    case "additionalProperties":
        return JSONSchemaField.additionalProperties(.boolean(false))
    case "items":
        guard let dictionary = value.object else { fatalError() }
        
        let mapped = dictionary.compactMap { item in
            return schemaFieldToOpenAIFormat(key: item.key, value: item.value)
        }
        
        return JSONSchemaField.items(OpenAISchema.init(fields: mapped))
    case "format":
        guard let string = value.string else { fatalError() }
        return JSONSchemaField.format(string)
    case "pattern":
        guard let string = value.string else { fatalError() }
        return JSONSchemaField.pattern(string)
//        print(value)
//        let mapped = dictionary.compactMap {
//            guard let subSchema = item.value.object else { return nil }
//            return (item.key, schemaObjectToOpenAIFormat(object: subSchema))
//        }
//        return JSONSchemaField.oneOf()
    default: fatalError("Unhandled key: \(key): \(value)")
    }
}

struct NullValue: JSONDocument {}

extension JSONSchemaInstanceType {
    fileprivate var typeName: [String] {
        switch self {
        case .integer: ["integer"]
        case .string: ["string"]
        case .boolean: ["boolean"]
        case .array: ["array"]
        case .object: ["object"]
        case .number: ["number"]
        case .null: ["null"]
        case .types(let types): types
        }
    }
    
    init(from typeName: String) {
        switch typeName {
        case "integer": self = .integer
        case "string": self = .string
        case "boolean": self = .boolean
        case "array": self = .array
        case "object": self = .object
        case "number": self = .number
        case "null": self = .null
        default:
            self = .types([typeName])
        }
    }
}
