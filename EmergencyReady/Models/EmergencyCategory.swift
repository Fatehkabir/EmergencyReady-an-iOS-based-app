import Foundation



struct EmergencyCategory: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var description: String
    var iconName: String
    var imageName: String
    var colorHex: String

    init(id: String, title: String, description: String, iconName: String = "exclamationmark.triangle.fill", imageName: String = "", colorHex: String = "#F26B21") {
        self.id = id
        self.title = title
        self.description = description
        self.iconName = iconName
        self.imageName = imageName
        self.colorHex = colorHex
    }
}
