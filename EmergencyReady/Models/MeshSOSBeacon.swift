import Foundation


struct MeshSOSBeacon: Identifiable, Codable, Equatable {
    let id: String
    let senderName: String
    let senderUserId: String
    let emergencyStatus: String
    let note: String
    let timestamp: Date

    var timeAgoString: String {
        let seconds = Int(Date().timeIntervalSince(timestamp))
        if seconds < 60 {
            return "Just now"
        } else if seconds < 3600 {
            return "\(seconds / 60)m ago"
        } else {
            return "\(seconds / 3600)h ago"
        }
    }
}
