import Foundation
import GRDB
import OpenAIAgentic
import MedicationHelperAgent

internal let testPrescription = {
    let json = """
        {
          "id" : "6A3F32E1-6F6E-4C06-BA18-C6A3B136914A",
          "date" : 781833600,
          "items" : [
            {
              "drugID" : "640004590",
              "numberOfDays" : 7,
              "dosage" : "1정, 1일 2회, 총 14정",
              "schedule" : "아침, 저녁 식후 즉시 복용. 통증 시 하루 최대 3회까지 복용."
            },
            {
              "drugID" : "642502460",
              "numberOfDays" : 14,
              "dosage" : "1정, 1일 2회, 총 28정",
              "schedule" : "아침, 저녁 식후 즉시 복용."
            },
            {
              "drugID" : "645301210",
              "numberOfDays" : 14,
              "dosage" : "1정, 1일 2회, 총 28정",
              "schedule" : "아침, 저녁 식후 즉시 복용."
            },
            {
              "drugID" : "644700140",
              "numberOfDays" : 14,
              "dosage" : "1정, 1일 2회, 총 28정",
              "schedule" : "아침, 저녁 식후 즉시 복용."
            },
            {
              "drugID" : "657306920",
              "numberOfDays" : 14,
              "dosage" : "1정, 1일 2회, 총 28정",
              "schedule" : "아침, 저녁 식후 즉시 복용."
            }
          ],
          "diseaseCode" : "S8200",
          "numberOfDays" : 14
        }
        """
    return [try! JSONDecoder().decode(Prescription.self, from: json.data(using: .utf8)!)]
}()

internal func setupDatabase() async throws {
    try UserDatabase.migrate()
    try await UserDatabase.queue.write { db in
        for prescription in testPrescription {
//            try prescription.insert(db)
            try prescription.upsert(db)
        }
    }
}
