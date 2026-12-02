import SwiftUI

struct SOSButton: View {
    let number: String
    var onMeshTap: (() -> Void)? = nil

    @State private var showingCallConfirm = false

    var body: some View {
        VStack(spacing: 8) {
            Button {
                triggerCall()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "phone.fill")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                        .padding(10)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text("EMERGENCY SOS")
                            .font(.headline.bold())
                            .foregroundColor(.white)
                        Text("One-tap direct emergency call")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [Theme.red, Color(hex: "#B91C1C") ?? Theme.red],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(12)
                .shadow(color: Theme.red.opacity(0.25), radius: 4, x: 0, y: 2)
            }
            .accessibilityLabel("Emergency SOS Call \(number)")

            if let onMeshTap = onMeshTap {
                Button(action: onMeshTap) {
                    HStack(spacing: 6) {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.caption2.bold())
                        Text("No cellular service? Tap for Offline SOS Mesh")
                            .font(.caption2)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .foregroundColor(Theme.textSecondary)
                    .padding(.vertical, 2)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func triggerCall() {
        let cleanNumber = number.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        if let url = URL(string: "tel://\(cleanNumber)") {
            if UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
            } else {
                print("Simulator or device cannot place phone calls: tel://\(cleanNumber)")
            }
        }
    }
}
