import SwiftUI


struct GuideCard: View {
    let guide: EmergencyGuide
    let color: Color
    var isFavorite: Bool = false
    var showChevron: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            DisasterCardImage(imageName: guide.imageName, color: color, height: 132)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(guide.title)
                        .font(.headline)
                        .foregroundColor(Theme.navy)
                        .multilineTextAlignment(.leading)
                    Text(guide.description)
                        .font(.caption)
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                if isFavorite {
                    Image(systemName: "heart.fill")
                        .foregroundColor(Theme.red)
                        .accessibilityLabel("Favorite")
                }
                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(Theme.textSecondary)
                }
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}
