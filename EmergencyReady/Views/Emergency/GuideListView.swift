import SwiftUI


struct GuideListView: View {
    @EnvironmentObject var data: EmergencyDataService
    @EnvironmentObject var checklistService: ChecklistService

    let category: EmergencyCategory

    private var guides: [EmergencyGuide] {
        data.guides(inCategory: category.id)
    }

    private var prepPct: Int {
        checklistService.preparationPercentage(forCategory: category.id)
    }

    private var categoryItems: [ChecklistItem] {
        checklistService.items(forCategory: category.id)
    }


    private var disasterTips: [String] {
        var list: [String] = []
        for guide in guides {
            for item in guide.thingsToDo {
                if !list.contains(item) {
                    list.append(item)
                }
            }
        }
        for tip in data.tips(inCategory: category.id) {
            if !list.contains(tip.text) {
                list.append(tip.text)
            }
        }
        return list
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {

                Text(category.description)
                    .font(.subheadline)
                    .foregroundColor(Theme.textSecondary)


                disasterPrepCard


                if !disasterTips.isEmpty {
                    disasterTipsSection
                }


                responseGuidesSection
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
    }


    private var disasterPrepCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "shield.checkered")
                        .font(.headline)
                        .foregroundColor(Color(hex: category.colorHex))
                    Text("\(category.title) Preparation")
                        .font(.headline)
                        .foregroundColor(Theme.navy)
                }

                Spacer()

                Text("\(prepPct)%")
                    .font(.title2.bold())
                    .foregroundColor(prepPct == 100 ? Theme.green : Theme.orange)
            }

            ProgressView(value: checklistService.progressFraction(forCategory: category.id))
                .tint(prepPct == 100 ? Theme.green : Theme.orange)

            HStack {
                Text("\(checklistService.completedCount(forCategory: category.id)) of \(categoryItems.count) prep tasks completed")
                    .font(.caption)
                    .foregroundColor(Theme.textSecondary)

                Spacer()

                if prepPct == 100 {
                    Text("Fully Prepared")
                        .font(.caption.bold())
                        .foregroundColor(Theme.green)
                }
            }


            if !categoryItems.isEmpty {
                Divider()
                    .padding(.vertical, 2)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Preparation Checklist:")
                        .font(.caption.bold())
                        .foregroundColor(Theme.navy)

                    ForEach(categoryItems) { item in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                checklistService.toggleItem(item)
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.subheadline)
                                    .foregroundColor(item.isCompleted ? Theme.green : Theme.textSecondary)

                                Text(item.title)
                                    .font(.caption)
                                    .foregroundColor(item.isCompleted ? Theme.textSecondary : Theme.navy)
                                    .strikethrough(item.isCompleted, color: Theme.textSecondary)
                                    .multilineTextAlignment(.leading)

                                Spacer()
                            }
                            .padding(.vertical, 2)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .cardStyle()
    }


    private var disasterTipsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(Theme.green)
                Text("Things To Do (Actionable Tips)")
                    .font(.headline)
                    .foregroundColor(Theme.navy)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(disasterTips, id: \.self) { tip in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundColor(Theme.green)
                            .padding(.top, 2)

                        Text(tip)
                            .font(.subheadline)
                            .foregroundColor(Theme.navy)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white)
                    .cornerRadius(8)
                }
            }
        }
    }


    private var responseGuidesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "book.pages.fill")
                    .foregroundColor(Color(hex: category.colorHex))
                Text("Emergency Response Guides")
                    .font(.headline)
                    .foregroundColor(Theme.navy)
            }

            if guides.isEmpty {
                EmptyStateView(
                    icon: "doc.text.magnifyingglass",
                    title: "No guides yet",
                    message: "There are no guides in this category."
                )
            } else {
                ForEach(guides) { guide in
                    NavigationLink {
                        GuideDetailView(guide: guide)
                    } label: {
                        GuideCard(
                            guide: guide,
                            color: Color(hex: category.colorHex),
                            showChevron: true
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
