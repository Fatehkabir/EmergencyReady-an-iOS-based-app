import SwiftUI

struct HomeView: View {
    private enum ActiveSheet: String, Identifiable {
        case admin
        case meshSOS

        var id: String { rawValue }
    }

    @EnvironmentObject var auth: FirebaseAuthService
    @EnvironmentObject var data: EmergencyDataService
    @EnvironmentObject var disasterService: DisasterAlertService

    @Binding var selectedTab: Int

    @State private var randomTip: SafetyTip? = nil
    @State private var showLogoutConfirmation = false
    @State private var activeSheet: ActiveSheet?

    private var currentAnnouncement: DisasterAlert? {
        activeAlerts.max { $0.createdAt < $1.createdAt }
    }

    private var eligibleTips: [SafetyTip] {
        guard let announcement = currentAnnouncement else { return data.tips }
        return data.tips(inCategory: announcement.categoryId)
    }

    private var dailyTip: SafetyTip? {
        guard !eligibleTips.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return eligibleTips[day % eligibleTips.count]
    }

    private var shownTip: SafetyTip? {
        if let randomTip, eligibleTips.contains(where: { $0.id == randomTip.id }) {
            return randomTip
        }
        return dailyTip
    }


    private var activeAlerts: [DisasterAlert] {
        disasterService.alerts.filter { $0.isActive && !$0.isExpired }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                headerView

                VStack(alignment: .leading, spacing: 16) {

                    regionalAlertsSection


                    meshBroadcastButton


                    tipSection


                    categorySection
                }
                .padding()
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog(
            "Log out of EmergencyReady?",
            isPresented: $showLogoutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Log Out", role: .destructive) { auth.logout() }
            Button("Cancel", role: .cancel) { }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .admin:
                AdminDashboardView()
            case .meshSOS:
                MeshSOSView()
            }
        }
        .onChange(of: auth.currentUser?.uid) { userId in
            guard userId == nil else { return }
            activeSheet = nil
            showLogoutConfirmation = false
        }
    }


    private var headerView: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Hello,")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
                Text(auth.displayName)
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }
            Spacer()

            Menu {
                Text(auth.userEmail)

                if auth.isAdmin {
                    Button {
                        activeSheet = .admin
                    } label: {
                        Label("Admin Command Center", systemImage: "lock.shield.fill")
                    }
                }

                Button(role: .destructive) {
                    showLogoutConfirmation = true
                } label: {
                    Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                }
            } label: {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.white)
            }
            .accessibilityLabel("Account menu")
        }
        .padding(.horizontal)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.navy.ignoresSafeArea(edges: .top))
    }


    private var regionalAlertsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "bell.badge.fill")
                    .foregroundColor(Theme.red)
                Text("EMERGENCY ANNOUNCEMENTS")
                    .font(.caption.bold())
                    .foregroundColor(Theme.red)
                Spacer()
            }

            if activeAlerts.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundColor(Theme.green)
                    Text("No active disaster advisories.")
                        .font(.caption)
                        .foregroundColor(Theme.navy)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.green.opacity(0.1))
                .cornerRadius(10)
            } else {
                ForEach(activeAlerts) { alert in
                    RegionalAlertBanner(alert: alert) { _ in
                        selectedTab = 1
                    }
                }
            }
        }
    }


    private var meshBroadcastButton: some View {
        NavigationLink {
            MeshSOSView()
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Theme.red.opacity(0.12))
                        .frame(width: 52, height: 52)

                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(Theme.red)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Offline SOS Mesh")
                            .font(.headline)
                            .foregroundColor(Theme.navy)

                        HStack(spacing: 4) {
                            Circle()
                                .fill(Theme.green)
                                .frame(width: 6, height: 6)
                            Text("100% Offline")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(Theme.green)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Theme.green.opacity(0.12))
                        .cornerRadius(6)
                    }

                    Text("Broadcast & scan emergency distress beacons over direct Wi-Fi & Bluetooth.")
                        .font(.caption)
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(Theme.textSecondary.opacity(0.7))
            }
            .padding(14)
            .background(Color.white)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Theme.red.opacity(0.25), lineWidth: 1.5)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Offline SOS Mesh Broadcast and Scanner")
    }


    private var syncStatusSection: some View {
        HStack(spacing: 6) {
            Image(systemName: disasterService.errorMessage != nil ? "wifi.slash" : "arrow.triangle.2.circlepath")
                .font(.caption2)
                .foregroundColor(Theme.textSecondary)

            if let syncTime = disasterService.lastSyncTime {
                Text("Alerts synced: \(syncTime.formatted(date: .omitted, time: .shortened)) (Cached offline)")
                    .font(.caption2)
                    .foregroundColor(Theme.textSecondary)
            } else {
                Text("Offline mode active • Guides loaded from local storage")
                    .font(.caption2)
                    .foregroundColor(Theme.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal, 4)
    }


    private var tipSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(currentAnnouncement.map {
                    "Safety Tip • \(data.category(withId: $0.categoryId)?.title ?? $0.categoryId.capitalized)"
                } ?? "Daily Safety Tip")
                    .font(.headline)
                    .foregroundColor(Theme.navy)
                Spacer()
                NavigationLink {
                    SafetyTipsView()
                } label: {
                    Text("All tips")
                        .font(.caption.bold())
                        .foregroundColor(Theme.orange)
                }
            }

            if let tip = shownTip {
                TipCard(
                    tip: tip,
                    categoryTitle: data.category(withId: tip.categoryId)?.title ?? "Safety",
                    color: data.color(forCategory: tip.categoryId)
                )
                .id(tip.id)
                .transition(.opacity)
            } else if let announcement = currentAnnouncement {
                Text("No safety tip is available for \(data.category(withId: announcement.categoryId)?.title ?? announcement.categoryId.capitalized) yet.")
                    .font(.caption)
                    .foregroundColor(Theme.textSecondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white)
                    .cornerRadius(12)
            }

            Button {
                showRandomTip()
            } label: {
                Label("Randomize recommendation", systemImage: "shuffle")
                    .font(.caption.bold())
                    .foregroundColor(Theme.navy)
            }
        }
    }


    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Emergency Categories")
                    .font(.headline)
                    .foregroundColor(Theme.navy)
                Spacer()
                Button {
                    selectedTab = 1
                } label: {
                    Text("See all guides")
                        .font(.caption.bold())
                        .foregroundColor(Theme.orange)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(data.categories) { category in
                        NavigationLink {
                            GuideListView(category: category)
                        } label: {
                            CategoryCard(category: category)
                                .frame(width: 165)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func showRandomTip() {
        guard !eligibleTips.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            randomTip = eligibleTips.randomElement()
        }
    }
}
