import SwiftUI


struct TipCard: View {
    let tip: SafetyTip
    let categoryTitle: String
    let color: Color
    var imageName: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            DisasterCardImage(
                imageName: imageName ?? "category-\(tip.categoryId)",
                color: color,
                height: 108
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(categoryTitle.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundColor(color)
                Text(tip.text)
                    .font(.subheadline)
                    .foregroundColor(Theme.navy)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}
