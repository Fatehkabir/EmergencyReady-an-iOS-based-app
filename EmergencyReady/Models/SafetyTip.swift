import Foundation


struct SafetyTip: Codable, Identifiable {
    let id: String
    let categoryId: String
    let text: String
    let iconName: String
}
