import Foundation


struct EmergencyGuide: Codable, Identifiable {
    let id: String
    let categoryId: String
    let title: String
    let description: String
    let iconName: String
    let imageName: String
    let steps: [String]
    let thingsToDo: [String]
    let thingsToAvoid: [String]
    let sourceName: String
    let sourceURL: String
}
