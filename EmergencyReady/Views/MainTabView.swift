import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {


            NavigationStack {
                HomeView(selectedTab: $selectedTab)
            }
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(0)


            NavigationStack {
                CategoryView()
            }
            .tabItem { Label("Guides", systemImage: "book.fill") }
            .tag(1)

        }
        .tint(Theme.orange)
    }
}
