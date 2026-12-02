import SwiftUI
import FirebaseCore
import FirebaseFirestore

@main
struct EmergencyReadyApp: App {

    init() {
        FirebaseApp.configure()


        let settings = Firestore.firestore().settings
        settings.cacheSettings = PersistentCacheSettings()
        Firestore.firestore().settings = settings
    }


    @StateObject private var authService = FirebaseAuthService()
    @StateObject private var dataService = EmergencyDataService()
    @StateObject private var disasterService = DisasterAlertService()
    @StateObject private var checklistService = ChecklistService()
    @StateObject private var meshService = MeshSOSService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authService)
                .environmentObject(dataService)
                .environmentObject(disasterService)
                .environmentObject(checklistService)
                .environmentObject(meshService)
                .onChange(of: authService.userEmail) { _ in
                    meshService.reset()
                }
        }
    }
}
