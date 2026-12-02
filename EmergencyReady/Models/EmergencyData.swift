import Foundation




struct EmergencyData: Codable {
    let categories: [EmergencyCategory]
    let guides: [EmergencyGuide]
    let tips: [SafetyTip]
}
