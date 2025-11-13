import Testing
import Foundation
import JSONSchema
import JSONSchemaBuilder
import OpenAI
import OpenAIAgentic
@testable import MedicationHelperAgent

@MainActor @Test func example() async throws {
    let chat = Chat(messages: [
        Message.user(.text("오늘 서울 날씨가 어때?"))
    ], availableTools: [
        #tool(testTool)
    ])
    
    try await chat.send()
    
    print(chat.transcript)
}

@MainActor @Test func scanPrescriptionTest() async throws {
    try UserDatabase.migrate()
    
    let imageURL = Bundle.module.url(forResource: "prescription_1", withExtension: "jpg")!
    let data = try Data(contentsOf: imageURL)
    let chat = Chat(messages: [
        Message.user(.image(data)),
        Message.user(.text("처방전 스캔해줘"))
    ], availableTools: [
        #tool(scanPrescription)
    ])
    
    try await chat.send()
    
    let result = try await UserDatabase.queue.read { db in
        try Prescription.fetchOne(db)
    }
    
    assert(result != nil)
    
    print(result!.jsonText!)
}

@MainActor @Test func fetchPrescriptionTest() async throws {
    try await setupDatabase()
//    print(Prescription.active)
//    return
    let chat = Chat {
        "나 오늘 저녁에 무슨 약 먹어야 해?"
    } tools: {
        #tool(fetchPrescription)
    }
    
    try await chat.send()
    
    print(chat.transcript)
    
}

//@MainActor @Test func fetchPrescriptionTest() async throws {
//    let drug = try await Drug.database.read { db in
//        Drug.fetchOne(db)
//    }
//    
//    drug?.instructions
//}

@MainActor @Test func fetchMedicationInfoTest() async throws {
    try await setupDatabase()
    let chat = Chat {
        "내가 먹고있는 약중에 우유랑 같이 먹으면 안되는 약이 있을까? 약 리스트 확인해서 알려줘"
    } tools: {
        #tool(fetchMedicationInfoByID)
        #tool(fetchPrescription)
    }
    
    try await chat.send()
    
    print(chat.transcript)
}

@MainActor @Test func doctool() async throws {
//    print(try! MedicationDocumentRequest.openAISchema.jsonText)
    let chat = Chat(messages: [
        Message.user(.text("자낙스랑 우유를 같이 먹어도 괜찮아?"))
    ], availableTools: [
        #tool(medicationDocTool)
    ])
    
    try await chat.send()
}
