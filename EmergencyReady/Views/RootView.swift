import SwiftUI





struct RootView: View {
    @EnvironmentObject var auth: FirebaseAuthService
    @EnvironmentObject var data: EmergencyDataService

    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                SplashView()
                    .transition(.opacity)
            } else if auth.currentUser != nil {
                MainTabView()
                    .transition(.opacity)
            } else {
                AuthFlowView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: showSplash)
        .animation(.easeInOut(duration: 0.4), value: auth.currentUser?.uid)
        .onAppear {
            data.loadData()

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                showSplash = false
            }
        }
    }
}


struct AuthFlowView: View {
    var body: some View {
        NavigationStack {
            LoginView()
        }
    }
}
