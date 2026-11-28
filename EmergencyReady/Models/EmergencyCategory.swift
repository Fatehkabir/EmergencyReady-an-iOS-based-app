import Foundation

// One emergency category / disaster (Fire, Flood, Cyclone, ...).
// Can be loaded from EmergencyData.json or created dynamically by Admin.
struct EmergencyCategory: Codable, Identifiable, Equatable {
    var id: String            // e.g. "flood", "landslide"
    var title: String         // e.g. "Flood Preparedness"
    var description: String   // short advisory text
    var iconName: String      // SF Symbol name, e.g. "drop.fill", "flame.fill"
    var imageName: String     // optional image asset name
    var colorHex: String      // accent colour, e.g. "#1E6FD9"

    init(id: String, title: String, description: String, iconName: String = "exclamationmark.triangle.fill", imageName: String = "", colorHex: String = "#F26B21") {
        self.id = id
        self.title = title
        self.description = description
        self.iconName = iconName
        self.imageName = imageName
        self.colorHex = colorHex
    }
}
