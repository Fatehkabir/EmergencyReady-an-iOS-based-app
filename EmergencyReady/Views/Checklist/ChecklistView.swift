import SwiftUI

struct ChecklistView: View {
    @EnvironmentObject var checklistService: ChecklistService

    @State private var selectedCategory = "all"
    @State private var showingAddItemAlert = false
    @State private var newItemTitle = ""

    private let categories: [(id: String, title: String)] = [
        ("all", "All"),
        ("flood", "Flood"),
        ("cyclone", "Cyclone"),
        ("fire", "Fire"),
        ("earthquake", "Earthquake"),
        ("lightning", "Lightning"),
        ("road", "Road"),
        ("firstaid", "First Aid"),
        ("general", "Survival Kit")
    ]

    private var filteredItems: [ChecklistItem] {
        checklistService.items(forCategory: selectedCategory)
    }

    private var currentProgressFraction: Double {
        selectedCategory == "all"
            ? checklistService.progressFraction
            : checklistService.progressFraction(forCategory: selectedCategory)
    }

    private var currentPercentage: Int {
        selectedCategory == "all"
            ? Int(checklistService.progressFraction * 100)
            : checklistService.preparationPercentage(forCategory: selectedCategory)
    }

    private var currentCompletedCount: Int {
        selectedCategory == "all"
            ? checklistService.completedCount
            : checklistService.completedCount(forCategory: selectedCategory)
    }

    private var currentTotalCount: Int {
        selectedCategory == "all"
            ? checklistService.items.count
            : checklistService.totalCount(forCategory: selectedCategory)
    }

    private var selectedCategoryTitle: String {
        categories.first(where: { $0.id == selectedCategory })?.title ?? "Preparation"
    }

    var body: some View {
        VStack(spacing: 0) {

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.id) { cat in
                        let pct = cat.id == "all"
                            ? Int(checklistService.progressFraction * 100)
                            : checklistService.preparationPercentage(forCategory: cat.id)

                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                selectedCategory = cat.id
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(cat.title)
                                Text("\(pct)%")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background((selectedCategory == cat.id ? Color.white : Theme.navy).opacity(0.15))
                                    .cornerRadius(6)
                            }
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(selectedCategory == cat.id ? Theme.navy : Color.white)
                            .foregroundColor(selectedCategory == cat.id ? .white : Theme.navy)
                            .cornerRadius(20)
                            .overlay(
                                Capsule()
                                    .stroke(selectedCategory == cat.id ? Theme.navy : Theme.textSecondary.opacity(0.3), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
            }
            .background(Theme.background)


            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(selectedCategoryTitle) Readiness")
                            .font(.headline)
                            .foregroundColor(Theme.navy)
                        Text("\(currentCompletedCount) of \(currentTotalCount) supplies & tasks ready")
                            .font(.caption)
                            .foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    Text("\(currentPercentage)%")
                        .font(.title2.bold())
                        .foregroundColor(currentPercentage == 100 ? Theme.green : Theme.orange)
                }

                ProgressView(value: currentProgressFraction)
                    .tint(currentPercentage == 100 ? Theme.green : Theme.orange)

                Text("Saved locally on device • Always available offline")
                    .font(.caption2)
                    .foregroundColor(Theme.textSecondary)
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
            .padding(.horizontal)
            .padding(.bottom, 8)


            if filteredItems.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checklist")
                        .font(.system(size: 36))
                        .foregroundColor(Theme.textSecondary.opacity(0.5))
                    Text("No checklist items in this category.")
                        .font(.subheadline)
                        .foregroundColor(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    Section(header: Text("\(selectedCategoryTitle) Checklist")) {
                        ForEach(filteredItems) { item in
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    checklistService.toggleItem(item)
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundColor(item.isCompleted ? Theme.green : Theme.textSecondary)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.subheadline)
                                            .foregroundColor(item.isCompleted ? Theme.textSecondary : Theme.navy)
                                            .strikethrough(item.isCompleted, color: Theme.textSecondary)

                                        if selectedCategory == "all" && item.categoryId != "general" {
                                            Text(item.categoryId.capitalized)
                                                .font(.caption2.bold())
                                                .foregroundColor(Theme.orange)
                                        }
                                    }

                                    Spacer()
                                }
                                .padding(.vertical, 2)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { offsets in
                            let itemsToDelete = offsets.map { filteredItems[$0] }
                            for item in itemsToDelete {
                                checklistService.deleteItem(withId: item.id)
                            }
                        }
                    }
                }
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Prep Checklist")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    newItemTitle = ""
                    showingAddItemAlert = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Item")
                    }
                    .fontWeight(.bold)
                    .foregroundColor(Theme.orange)
                }
            }
        }
        .alert("Add Checklist Item", isPresented: $showingAddItemAlert) {
            TextField("e.g. Extra batteries", text: $newItemTitle)
            Button("Cancel", role: .cancel) { }
            Button("Add") {
                checklistService.addItem(
                    title: newItemTitle,
                    categoryId: selectedCategory == "all" ? "general" : selectedCategory
                )
            }
        } message: {
            Text("Add an emergency supply or task to \(selectedCategoryTitle).")
        }
    }
}
