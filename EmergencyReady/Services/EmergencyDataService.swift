import Foundation
import SwiftUI
import FirebaseFirestore

// Loads EmergencyData.json from the app bundle, merges custom Admin categories & guides,
// and syncs with Firestore disaster_categories for cloud updates.
class EmergencyDataService: ObservableObject {
    @Published var categories: [EmergencyCategory] = []
    @Published var guides: [EmergencyGuide] = []
    @Published var tips: [SafetyTip] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

    private let customCategoriesKey = "EmergencyReady_Custom_Categories_V2"
    private let deletedCategoriesKey = "EmergencyReady_Deleted_Categories_V2"
    private let customTipsKey = "EmergencyReady_Custom_Tips_V2"
    private let deletedTipsKey = "EmergencyReady_Deleted_Tips_V2"
    private var db: Firestore { Firestore.firestore() }
    private var categoriesListener: ListenerRegistration?

    private var deletedCategoryIds: Set<String> {
        get {
            let list = UserDefaults.standard.stringArray(forKey: deletedCategoriesKey) ?? []
            return Set(list)
        }
        set {
            UserDefaults.standard.set(Array(newValue), forKey: deletedCategoriesKey)
        }
    }

    private var deletedTipIds: Set<String> {
        get {
            let list = UserDefaults.standard.stringArray(forKey: deletedTipsKey) ?? []
            return Set(list)
        }
        set {
            UserDefaults.standard.set(Array(newValue), forKey: deletedTipsKey)
        }
    }

    // Reads and decodes the JSON file, merges with local customizations and starts Firestore sync.
    func loadData() {
        if !categories.isEmpty { return }
        isLoading = true
        errorMessage = nil

        // 1. Find the file inside the app bundle.
        guard let url = Bundle.main.url(forResource: "EmergencyData", withExtension: "json") else {
            errorMessage = "EmergencyData.json was not found in the app bundle."
            isLoading = false
            return
        }

        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(EmergencyData.self, from: data)
            var baseCategories = decoded.categories
            var baseTips = decoded.tips
            self.guides = decoded.guides

            // Filter out locally deleted categories
            let deletedCats = self.deletedCategoryIds
            baseCategories.removeAll { deletedCats.contains($0.id) }

            // 2. Merge locally stored custom / modified categories
            if let customData = UserDefaults.standard.data(forKey: customCategoriesKey),
               let customList = try? JSONDecoder().decode([EmergencyCategory].self, from: customData) {
                for item in customList {
                    if !deletedCats.contains(item.id) {
                        if let idx = baseCategories.firstIndex(where: { $0.id == item.id }) {
                            baseCategories[idx] = item
                        } else {
                            baseCategories.append(item)
                        }
                    }
                }
            }

            // Filter out deleted tips and merge custom tips
            let deletedTips = self.deletedTipIds
            baseTips.removeAll { deletedTips.contains($0.id) }
            if let customTipsData = UserDefaults.standard.data(forKey: customTipsKey),
               let customTipsList = try? JSONDecoder().decode([SafetyTip].self, from: customTipsData) {
                for tip in customTipsList {
                    if !deletedTips.contains(tip.id) {
                        if let idx = baseTips.firstIndex(where: { $0.id == tip.id }) {
                            baseTips[idx] = tip
                        } else {
                            baseTips.append(tip)
                        }
                    }
                }
            }

            self.categories = baseCategories
            self.tips = baseTips
        } catch {
            errorMessage = "Could not read emergency data: \(error.localizedDescription)"
        }
        isLoading = false

        // 3. Start cloud sync
        startFirestoreSync()
    }

    // MARK: - Admin Category Operations (CRUD)

    func addCategory(_ category: EmergencyCategory) {
        var deleted = deletedCategoryIds
        deleted.remove(category.id)
        deletedCategoryIds = deleted

        if let idx = categories.firstIndex(where: { $0.id == category.id }) {
            categories[idx] = category
        } else {
            categories.append(category)
        }
        saveCustomCategories()
        publishCategoryToFirestore(category)
    }

    func updateCategory(_ category: EmergencyCategory) {
        if let idx = categories.firstIndex(where: { $0.id == category.id }) {
            categories[idx] = category
            saveCustomCategories()
            publishCategoryToFirestore(category)
        }
    }

    func deleteCategory(withId id: String) {
        var deleted = deletedCategoryIds
        deleted.insert(id)
        deletedCategoryIds = deleted

        categories.removeAll { $0.id == id }
        // Also remove guides associated with this category
        guides.removeAll { $0.categoryId == id }
        tips.removeAll { $0.categoryId == id }
        saveCustomCategories()
        saveCustomTips()
        deleteCategoryFromFirestore(id)
    }

    private func saveCustomCategories() {
        if let encoded = try? JSONEncoder().encode(categories) {
            UserDefaults.standard.set(encoded, forKey: customCategoriesKey)
        }
    }

    private func saveCustomTips() {
        if let encoded = try? JSONEncoder().encode(tips) {
            UserDefaults.standard.set(encoded, forKey: customTipsKey)
        }
    }

    // MARK: - Firestore Sync
    private func publishCategoryToFirestore(_ category: EmergencyCategory) {
        let docData: [String: Any] = [
            "id": category.id,
            "title": category.title,
            "description": category.description,
            "iconName": category.iconName,
            "imageName": category.imageName,
            "colorHex": category.colorHex
        ]
        db.collection("disaster_categories").document(category.id).setData(docData, merge: true) { error in
            if let error = error {
                print("EmergencyDataService: Firestore category sync notice: \(error.localizedDescription)")
            }
        }
    }

    private func deleteCategoryFromFirestore(_ id: String) {
        db.collection("disaster_categories").document(id).delete { error in
            if let error = error {
                print("EmergencyDataService: Firestore delete category notice: \(error.localizedDescription)")
            }
        }
    }

    private func startFirestoreSync() {
        categoriesListener?.remove()
        categoriesListener = db.collection("disaster_categories").addSnapshotListener { [weak self] snapshot, _ in
            guard let self = self, let documents = snapshot?.documents else { return }
            DispatchQueue.main.async {
                for doc in documents {
                    let d = doc.data()
                    guard let id = d["id"] as? String,
                          let title = d["title"] as? String,
                          let description = d["description"] as? String else { continue }
                    let iconName = d["iconName"] as? String ?? "exclamationmark.triangle.fill"
                    let imageName = d["imageName"] as? String ?? ""
                    let colorHex = d["colorHex"] as? String ?? "#F26B21"

                    let cat = EmergencyCategory(
                        id: id,
                        title: title,
                        description: description,
                        iconName: iconName,
                        imageName: imageName,
                        colorHex: colorHex
                    )

                    // Skip if user locally deleted this category
                    if self.deletedCategoryIds.contains(cat.id) {
                        continue
                    }

                    if let idx = self.categories.firstIndex(where: { $0.id == cat.id }) {
                        self.categories[idx] = cat
                    } else {
                        self.categories.append(cat)
                    }
                }
                self.saveCustomCategories()
            }
        }
    }

    // MARK: - Helper lookups used by several screens

    func category(withId id: String) -> EmergencyCategory? {
        categories.first { $0.id == id }
    }

    func guide(withId id: String) -> EmergencyGuide? {
        guides.first { $0.id == id }
    }

    // Accent colour of a category (used by guide and tip cards).
    func color(forCategory categoryId: String) -> Color {
        if let category = category(withId: categoryId) {
            return Color(hex: category.colorHex)
        }
        return Theme.orange
    }

    func guides(inCategory categoryId: String) -> [EmergencyGuide] {
        guides.filter { $0.categoryId == categoryId }
    }

    func tips(inCategory categoryId: String) -> [SafetyTip] {
        tips.filter { $0.categoryId == categoryId }
    }

    // MARK: - Admin Features (Add / Update / Delete Guides & Tips)

    func addGuide(_ guide: EmergencyGuide) {
        guides.append(guide)
    }

    func updateGuide(_ guide: EmergencyGuide) {
        if let index = guides.firstIndex(where: { $0.id == guide.id }) {
            guides[index] = guide
        }
    }

    func deleteGuide(withId id: String) {
        guides.removeAll { $0.id == id }
    }

    func addTip(_ tip: SafetyTip) {
        var deleted = deletedTipIds
        deleted.remove(tip.id)
        deletedTipIds = deleted

        if let index = tips.firstIndex(where: { $0.id == tip.id }) {
            tips[index] = tip
        } else {
            tips.append(tip)
        }
        saveCustomTips()
    }

    func updateTip(_ tip: SafetyTip) {
        if let index = tips.firstIndex(where: { $0.id == tip.id }) {
            tips[index] = tip
            saveCustomTips()
        }
    }

    func deleteTip(withId id: String) {
        var deleted = deletedTipIds
        deleted.insert(id)
        deletedTipIds = deleted

        tips.removeAll { $0.id == id }
        saveCustomTips()
    }
}
