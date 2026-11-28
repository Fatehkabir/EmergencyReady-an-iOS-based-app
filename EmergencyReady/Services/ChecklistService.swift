import Foundation
import SwiftUI
import Combine

// Manages the Preparedness Checklist locally in UserDefaults so it is 100% functional offline.
// Supports overall and per-disaster preparation percentages.
class ChecklistService: ObservableObject {
    @Published var items: [ChecklistItem] = []

    private let storageKey = "EmergencyReady_Checklist_Items_V2"
    private let hasInitializedKey = "EmergencyReady_Checklist_Initialized_V2"

    init() {
        loadItems()
    }

    func loadItems() {
        if UserDefaults.standard.bool(forKey: hasInitializedKey) {
            if let data = UserDefaults.standard.data(forKey: storageKey),
               let decoded = try? JSONDecoder().decode([ChecklistItem].self, from: data) {
                self.items = decoded
            } else {
                self.items = []
            }
        } else {
            // First run: Seed default emergency survival kit & disaster-specific items
            self.items = ChecklistItem.defaultItems
            UserDefaults.standard.set(true, forKey: hasInitializedKey)
            saveItems()
        }
    }

    func toggleItem(_ item: ChecklistItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index].isCompleted.toggle()
            saveItems()
        }
    }

    func addItem(title: String, categoryId: String = "general") {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let newItem = ChecklistItem(
            id: UUID().uuidString,
            title: clean,
            isCompleted: false,
            categoryId: categoryId,
            createdAt: Date()
        )
        items.insert(newItem, at: 0)
        saveItems()
    }

    func updateItem(id: String, title: String, categoryId: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        if let idx = items.firstIndex(where: { $0.id == id }) {
            items[idx].title = clean
            items[idx].categoryId = categoryId
            saveItems()
        }
    }

    func deleteItem(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
        saveItems()
    }

    func deleteItem(withId id: String) {
        items.removeAll { $0.id == id }
        saveItems()
    }

    func resetToDefaults() {
        items = ChecklistItem.defaultItems
        saveItems()
    }

    // MARK: - Overall Progress
    var completedCount: Int {
        items.filter { $0.isCompleted }.count
    }

    var progressFraction: Double {
        items.isEmpty ? 0 : Double(completedCount) / Double(items.count)
    }

    // MARK: - Per-Disaster Preparation Metrics
    func items(forCategory categoryId: String) -> [ChecklistItem] {
        if categoryId.lowercased() == "all" {
            return items
        }
        return items.filter { $0.categoryId.lowercased() == categoryId.lowercased() }
    }

    func completedCount(forCategory categoryId: String) -> Int {
        items(forCategory: categoryId).filter { $0.isCompleted }.count
    }

    func totalCount(forCategory categoryId: String) -> Int {
        items(forCategory: categoryId).count
    }

    func progressFraction(forCategory categoryId: String) -> Double {
        let total = totalCount(forCategory: categoryId)
        guard total > 0 else { return 0 }
        return Double(completedCount(forCategory: categoryId)) / Double(total)
    }

    func preparationPercentage(forCategory categoryId: String) -> Int {
        Int(progressFraction(forCategory: categoryId) * 100)
    }

    private func saveItems() {
        if let encoded = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
}
