import SwiftUI


struct CategoryCard: View {
    @EnvironmentObject var checklistService: ChecklistService

    let category: EmergencyCategory

    private var prepPct: Int {
        checklistService.preparationPercentage(forCategory: category.id)
    }

    var body: some View {
        VStack(spacing: 0) {
            DisasterCardImage(
                imageName: category.imageName,
                color: Color(hex: category.colorHex),
                height: 104
            )

            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top) {
                    Text(category.title)
                        .font(.headline)
                        .foregroundColor(Theme.navy)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 4)

                    HStack(spacing: 3) {
                        Image(systemName: prepPct == 100 ? "checkmark.shield.fill" : "shield.lefthalf.filled")
                            .font(.caption2)
                        Text("\(prepPct)%")
                            .font(.caption2.bold())
                    }
                    .foregroundColor(prepPct == 100 ? Theme.green : (prepPct > 0 ? Theme.orange : Theme.textSecondary))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background((prepPct == 100 ? Theme.green : (prepPct > 0 ? Theme.orange : Theme.textSecondary)).opacity(0.12))
                    .cornerRadius(8)
                }

                Text(category.description)
                    .font(.caption)
                    .foregroundColor(Theme.textSecondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)

                ProgressView(value: checklistService.progressFraction(forCategory: category.id))
                    .tint(prepPct == 100 ? Theme.green : Theme.orange)
                    .scaleEffect(x: 1, y: 0.7, anchor: .center)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, minHeight: 236, alignment: .top)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}
