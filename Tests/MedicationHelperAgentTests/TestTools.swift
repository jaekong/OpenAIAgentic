import Foundation
import JSONSchema
import JSONSchemaBuilder
import OpenAI
import OpenAIAgentic
import MedicationHelperAgent

public struct MedicationDocumentRequest: Codable, Sendable, Schemable, FunctionValue {
    /// ID of the medication.
    var medicationID: String
    
    /// The type of document you are requesting.
    var requestedDocumentType: MedicationDocumentType
    
    public static var schema: some JSONSchemaComponent {
        JSONObject {
            JSONProperty(key: "medicationID") {
                JSONString()
                    .description("ID of the medication.")
            }.required()
            JSONProperty(key: "requestedDocumentType") {
                MedicationDocumentType.schema
                    .description("Requested document's type.")
            }.required()
        }
    }
}

/// Given a category and the ID of medication, returns a detailed description about the medication.
@FnTool
public func medicationDocTool(_ request: MedicationDocumentRequest, _ context: Chat) -> String {
    print(request)
    return "success"
}
