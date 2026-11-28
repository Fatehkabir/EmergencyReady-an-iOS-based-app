import Foundation

struct DisasterAlert: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var description: String
    var categoryId: String
    var severity: String       // "Minor", "Moderate", "Severe", "Extreme"
    var isActive: Bool
    var createdAt: Date
    var expiresAt: Date
    var createdBy: String

    var isExpired: Bool {
        Date() > expiresAt
    }
}

