import SwiftUI
import FirebaseFirestore

enum AdminTab: String, CaseIterable, Identifiable {
    case announcements = "Announcements"
    case disasters = "Disasters"
    case prepLists = "Prep Tasks"
    case thingsToDo = "Things to Do"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .announcements: return "bell.badge.fill"
        case .disasters: return "tornado"
        case .prepLists: return "checklist"
        case .thingsToDo: return "checkmark.seal.fill"
        }
    }
}

struct AdminDashboardView: View {
    @EnvironmentObject var disasterService: DisasterAlertService
    @EnvironmentObject var data: EmergencyDataService
    @EnvironmentObject var checklistService: ChecklistService
    @EnvironmentObject var auth: FirebaseAuthService
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab: AdminTab = .announcements


    @State private var showingCreateAlert = false
    @State private var alertToEdit: DisasterAlert? = nil


    @State private var showingAddDisaster = false
    @State private var disasterToEdit: EmergencyCategory? = nil


    @State private var selectedPrepDisaster = "flood"
    @State private var showingAddPrepItem = false
    @State private var itemToEdit: ChecklistItem? = nil


    @State private var selectedTipDisaster = "flood"
    @State private var showingAddTip = false
    @State private var tipToEdit: SafetyTip? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                adminHeader


                Picker("Admin Section", selection: $selectedTab) {
                    ForEach(AdminTab.allCases) { tab in
                        Label(tab.rawValue, systemImage: tab.iconName).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Theme.background)


                Group {
                    switch selectedTab {
                    case .announcements:
                        broadcastsSection
                    case .disasters:
                        disastersSection
                    case .prepLists:
                        prepListsSection
                    case .thingsToDo:
                        thingsToDoSection
                    }
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Admin Command Center")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    trailingActionButton
                }
            }

            .sheet(isPresented: $showingCreateAlert) {
                AdminCreateAlertView(alertToEdit: nil)
            }
            .sheet(item: $alertToEdit) { alert in
                AdminCreateAlertView(alertToEdit: alert)
            }
            .sheet(isPresented: $showingAddDisaster) {
                AdminDisasterFormView(disasterToEdit: nil)
            }
            .sheet(item: $disasterToEdit) { category in
                AdminDisasterFormView(disasterToEdit: category)
            }
            .sheet(isPresented: $showingAddPrepItem) {
                AdminPrepItemFormView(initialCategory: selectedPrepDisaster, itemToEdit: nil)
            }
            .sheet(item: $itemToEdit) { item in
                AdminPrepItemFormView(initialCategory: item.categoryId, itemToEdit: item)
            }
            .sheet(isPresented: $showingAddTip) {
                AdminTipFormView(initialCategory: selectedTipDisaster, tipToEdit: nil)
            }
            .sheet(item: $tipToEdit) { tip in
                AdminTipFormView(initialCategory: tip.categoryId, tipToEdit: tip)
            }
        }
    }


    private var adminHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 32))
                .foregroundColor(Theme.orange)

            VStack(alignment: .leading, spacing: 2) {
                Text("Administrator Portal")
                    .font(.headline)
                    .foregroundColor(Theme.navy)
                Text("Active account: \(auth.userEmail)")
                    .font(.caption)
                    .foregroundColor(Theme.textSecondary)
            }
            Spacer()
        }
        .padding()
        .background(Color.white)
    }


    @ViewBuilder
    private var trailingActionButton: some View {
        switch selectedTab {
        case .announcements:
            Button {
                showingCreateAlert = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                    Text("New Announcement")
                }
                .font(.subheadline.bold())
                .foregroundColor(Theme.orange)
            }
        case .disasters:
            Button {
                showingAddDisaster = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Disaster")
                }
                .font(.subheadline.bold())
                .foregroundColor(Theme.orange)
            }
        case .prepLists:
            Button {
                showingAddPrepItem = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Task")
                }
                .font(.subheadline.bold())
                .foregroundColor(Theme.orange)
            }
        case .thingsToDo:
            Button {
                showingAddTip = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Tip")
                }
                .font(.subheadline.bold())
                .foregroundColor(Theme.orange)
            }
        }
    }


    private var broadcastsSection: some View {
        List {
            Section(header: Text("Emergency Announcements (\(disasterService.alerts.count))")) {
                if disasterService.alerts.isEmpty {
                    Text("No active disaster alerts. Tap '+ New Alert' to broadcast an emergency advisory to citizens.")
                        .font(.subheadline)
                        .foregroundColor(Theme.textSecondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(disasterService.alerts) { alert in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(alert.severity.uppercased())
                                    .font(.caption2.bold())
                                    .foregroundColor(alert.severity.lowercased() == "extreme" || alert.severity.lowercased() == "severe" ? Theme.red : Theme.orange)

                                Spacer()

                                Button {
                                    disasterService.toggleAlertStatus(alert)
                                } label: {
                                    Text(alert.isActive ? "ACTIVE" : "PAUSED")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(alert.isActive ? Theme.green.opacity(0.15) : Color.gray.opacity(0.2))
                                        .foregroundColor(alert.isActive ? Theme.green : Color.gray)
                                        .cornerRadius(4)
                                }
                                .buttonStyle(.plain)
                            }

                            Text(alert.title)
                                .font(.headline)
                                .foregroundColor(Theme.navy)

                            if !alert.description.isEmpty {
                                Text(alert.description)
                                    .font(.caption)
                                    .foregroundColor(Theme.textSecondary)
                                    .lineLimit(2)
                            }

                            HStack {
                                Text("Expires: \(alert.expiresAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption2)
                                    .foregroundColor(Theme.textSecondary)
                                Spacer()
                                Button("Edit") {
                                    alertToEdit = alert
                                }
                                .font(.caption.bold())
                                .foregroundColor(Theme.orange)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            let alert = disasterService.alerts[index]
                            disasterService.deleteAlert(id: alert.id)
                        }
                    }
                }
            }
        }
    }


    private var disastersSection: some View {
        List {
            Section(header: Text("Manage Disasters & Hazards (\(data.categories.count))")) {
                ForEach(data.categories) { category in
                    HStack(spacing: 12) {
                        Image(systemName: category.iconName)
                            .font(.title2)
                            .foregroundColor(Color(hex: category.colorHex))
                            .frame(width: 40, height: 40)
                            .background(Color(hex: category.colorHex).opacity(0.15))
                            .cornerRadius(8)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(category.title)
                                .font(.headline)
                                .foregroundColor(Theme.navy)
                            Text(category.description)
                                .font(.caption)
                                .foregroundColor(Theme.textSecondary)
                                .lineLimit(1)
                            Text("\(checklistService.totalCount(forCategory: category.id)) prep tasks • \(data.guides(inCategory: category.id).count) guides")
                                .font(.caption2)
                                .foregroundColor(Theme.orange)
                        }

                        Spacer()

                        Button {
                            disasterToEdit = category
                        } label: {
                            Image(systemName: "pencil.circle.fill")
                                .font(.title3)
                                .foregroundColor(Theme.orange)
                        }
                        .buttonStyle(.plain)

                        Button(role: .destructive) {
                            data.deleteCategory(withId: category.id)
                        } label: {
                            Image(systemName: "trash.circle.fill")
                                .font(.title3)
                                .foregroundColor(Theme.red)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        let cat = data.categories[index]
                        data.deleteCategory(withId: cat.id)
                    }
                }
            }
        }
    }


    private var prepListsSection: some View {
        VStack(spacing: 0) {

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(data.categories) { cat in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                selectedPrepDisaster = cat.id
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: cat.iconName)
                                Text(cat.title)
                                Text("(\(checklistService.totalCount(forCategory: cat.id)))")
                                    .font(.caption2)
                            }
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(selectedPrepDisaster == cat.id ? Theme.navy : Color.white)
                            .foregroundColor(selectedPrepDisaster == cat.id ? .white : Theme.navy)
                            .cornerRadius(16)
                            .overlay(Capsule().stroke(selectedPrepDisaster == cat.id ? Theme.navy : Theme.textSecondary.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .background(Theme.background)

            let items = checklistService.items(forCategory: selectedPrepDisaster)

            List {
                Section(header: Text("Prep Tasks for \(data.category(withId: selectedPrepDisaster)?.title ?? selectedPrepDisaster.capitalized) (\(items.count))")) {
                    if items.isEmpty {
                        Text("No preparation tasks configured for this disaster. Tap '+ Add Task' above to create one.")
                            .font(.subheadline)
                            .foregroundColor(Theme.textSecondary)
                            .padding(.vertical, 8)
                    } else {
                        ForEach(items) { item in
                            HStack(spacing: 12) {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.subheadline)
                                    .foregroundColor(item.isCompleted ? Theme.green : Theme.textSecondary)

                                Text(item.title)
                                    .font(.subheadline)
                                    .foregroundColor(Theme.navy)

                                Spacer()

                                Button {
                                    itemToEdit = item
                                } label: {
                                    Image(systemName: "pencil")
                                        .font(.caption.bold())
                                        .foregroundColor(Theme.orange)
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    checklistService.deleteItem(withId: item.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption.bold())
                                        .foregroundColor(Theme.red)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 2)
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                let item = items[index]
                                checklistService.deleteItem(withId: item.id)
                            }
                        }
                    }
                }
            }
        }
    }


    private var thingsToDoSection: some View {
        VStack(spacing: 0) {

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(data.categories) { cat in
                        Button {
                            withAnimation { selectedTipDisaster = cat.id }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: cat.iconName)
                                Text(cat.title)
                                Text("(\(data.tips(inCategory: cat.id).count))").font(.caption2)
                            }
                            .font(.caption.bold())
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(selectedTipDisaster == cat.id ? Theme.navy : Color.white)
                            .foregroundColor(selectedTipDisaster == cat.id ? .white : Theme.navy)
                            .cornerRadius(16)
                            .overlay(
                                Capsule().stroke(
                                    selectedTipDisaster == cat.id ? Theme.navy : Theme.textSecondary.opacity(0.3),
                                    lineWidth: 1
                                )
                            )
                        }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal).padding(.vertical, 8)
            }
            .background(Theme.background)

            let tips = data.tips(inCategory: selectedTipDisaster)
            List {
                Section(header: Text("Actionable Tips for \(data.category(withId: selectedTipDisaster)?.title ?? selectedTipDisaster.capitalized) (\(tips.count))")) {
                    if tips.isEmpty {
                        Text("No actionable tips yet. Tap '+ Add Tip' to create one.")
                            .font(.subheadline)
                            .foregroundColor(Theme.textSecondary)
                            .padding(.vertical, 8)
                    } else {
                        ForEach(tips) { tip in
                            HStack(spacing: 12) {
                                Image(systemName: tip.iconName)
                                    .font(.subheadline)
                                    .foregroundColor(Theme.green)
                                Text(tip.text)
                                    .font(.subheadline)
                                    .foregroundColor(Theme.navy)
                                Spacer()
                                Button { tipToEdit = tip } label: {
                                    Image(systemName: "pencil")
                                        .font(.caption.bold())
                                        .foregroundColor(Theme.orange)
                                }.buttonStyle(.plain)
                                Button(role: .destructive) {
                                    data.deleteTip(withId: tip.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption.bold())
                                        .foregroundColor(.red)
                                }.buttonStyle(.plain)
                            }
                            .padding(.vertical, 2)
                        }
                        .onDelete { indexSet in
                            for idx in indexSet { data.deleteTip(withId: tips[idx].id) }
                        }
                    }
                }
            }
        }
    }
}


struct AdminTipFormView: View {
    @EnvironmentObject var data: EmergencyDataService
    @Environment(\.dismiss) private var dismiss

    let initialCategory: String
    let tipToEdit: SafetyTip?

    @State private var text = ""
    @State private var iconName = "checkmark.seal.fill"
    @State private var categoryId = "flood"

    var isEditing: Bool { tipToEdit != nil }

    private let availableIcons = [
        "checkmark.seal.fill", "exclamationmark.triangle.fill",
        "shield.fill", "bolt.fill", "drop.fill",
        "flame.fill", "cross.case.fill", "figure.walk",
        "house.fill", "phone.fill"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Tip / Action") {
                    TextField("e.g. Move to higher ground immediately", text: $text, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Disaster Category") {
                    Picker("Disaster", selection: $categoryId) {
                        ForEach(data.categories) { cat in
                            Text(cat.title).tag(cat.id)
                        }
                    }
                }

                Section("Icon") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(availableIcons, id: \.self) { icon in
                                Button {
                                    iconName = icon
                                } label: {
                                    Image(systemName: icon)
                                        .font(.title2)
                                        .frame(width: 44, height: 44)
                                        .background(iconName == icon ? Theme.orange.opacity(0.2) : Theme.background)
                                        .foregroundColor(iconName == icon ? Theme.orange : Theme.navy)
                                        .cornerRadius(8)
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }

                if isEditing, let tip = tipToEdit {
                    Section {
                        Button(role: .destructive) {
                            data.deleteTip(withId: tip.id)
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Label("Delete Tip", systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Tip" : "Add Actionable Tip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !clean.isEmpty else { return }
                        if let tip = tipToEdit {
                            data.updateTip(SafetyTip(id: tip.id, categoryId: categoryId, text: clean, iconName: iconName))
                        } else {
                            data.addTip(SafetyTip(id: UUID().uuidString, categoryId: categoryId, text: clean, iconName: iconName))
                        }
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let tip = tipToEdit {
                    text = tip.text
                    iconName = tip.iconName
                    categoryId = tip.categoryId
                } else {
                    categoryId = initialCategory
                }
            }
        }
    }
}


struct AdminDisasterFormView: View {
    @EnvironmentObject var data: EmergencyDataService
    @Environment(\.dismiss) private var dismiss

    let disasterToEdit: EmergencyCategory?

    @State private var id = ""
    @State private var title = ""
    @State private var description = ""
    @State private var iconName = "tornado"
    @State private var colorHex = "#1E6FD9"

    var isEditing: Bool { disasterToEdit != nil }

    private let availableIcons = [
        "drop.fill", "tornado", "flame.fill", "waveform.path.ecg",
        "bolt.fill", "car.fill", "cross.case.fill", "wind",
        "sun.max.fill", "mountain.2.fill", "exclamationmark.triangle.fill"
    ]

    private let availableColors = [
        "#1E6FD9", "#0284C7", "#E8501F", "#8B5E34",
        "#EAB308", "#475569", "#2E9E5B", "#DC2626"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Disaster Details") {
                    if !isEditing {
                        TextField("Identifier (e.g. tsunami, landslide)", text: $id)
                            .autocapitalization(.none)
                    }
                    TextField("Disaster Name (e.g. Coastal Landslide)", text: $title)
                    TextField("Advisory Description", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Symbol Icon") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(availableIcons, id: \.self) { icon in
                                Button {
                                    iconName = icon
                                } label: {
                                    Image(systemName: icon)
                                        .font(.title2)
                                        .frame(width: 44, height: 44)
                                        .background(iconName == icon ? Theme.orange.opacity(0.2) : Theme.background)
                                        .foregroundColor(iconName == icon ? Theme.orange : Theme.navy)
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(iconName == icon ? Theme.orange : Color.clear, lineWidth: 2))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Theme Color") {
                    HStack(spacing: 10) {
                        ForEach(availableColors, id: \.self) { hex in
                            Button {
                                colorHex = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: colorHex == hex ? 3 : 0)
                                    )
                                    .shadow(radius: colorHex == hex ? 2 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if isEditing, let cat = disasterToEdit {
                    Section {
                        Button(role: .destructive) {
                            data.deleteCategory(withId: cat.id)
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Label("Delete Disaster", systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Disaster" : "Add Disaster")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveDisaster()
                    }
                    .fontWeight(.bold)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let cat = disasterToEdit {
                    id = cat.id
                    title = cat.title
                    description = cat.description
                    iconName = cat.iconName
                    colorHex = cat.colorHex
                } else {
                    id = "disaster-\(Int(Date().timeIntervalSince1970) % 1000)"
                }
            }
        }
    }

    private func saveDisaster() {
        let cleanId = id.trimmingCharacters(in: .whitespaces).lowercased()
        let cleanTitle = title.trimmingCharacters(in: .whitespaces)
        let category = EmergencyCategory(
            id: cleanId,
            title: cleanTitle,
            description: description,
            iconName: iconName,
            imageName: "",
            colorHex: colorHex
        )

        if isEditing {
            data.updateCategory(category)
        } else {
            data.addCategory(category)
        }
        dismiss()
    }
}


struct AdminPrepItemFormView: View {
    @EnvironmentObject var checklistService: ChecklistService
    @EnvironmentObject var data: EmergencyDataService
    @Environment(\.dismiss) private var dismiss

    let initialCategory: String
    let itemToEdit: ChecklistItem?

    @State private var title = ""
    @State private var categoryId = "flood"

    var isEditing: Bool { itemToEdit != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Task Details") {
                    TextField("e.g. Stock 10L clean water in sealed cans", text: $title, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Associated Disaster Category") {
                    Picker("Disaster", selection: $categoryId) {
                        ForEach(data.categories) { cat in
                            Text(cat.title).tag(cat.id)
                        }
                        Text("General Survival Kit").tag("general")
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Preparation Task" : "New Preparation Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        if let item = itemToEdit {
                            checklistService.updateItem(id: item.id, title: title, categoryId: categoryId)
                        } else {
                            checklistService.addItem(title: title, categoryId: categoryId)
                        }
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let item = itemToEdit {
                    title = item.title
                    categoryId = item.categoryId
                } else {
                    categoryId = initialCategory
                }
            }
        }
    }
}


struct AdminCreateAlertView: View {
    @EnvironmentObject var disasterService: DisasterAlertService
    @EnvironmentObject var auth: FirebaseAuthService
    @EnvironmentObject var data: EmergencyDataService
    @Environment(\.dismiss) private var dismiss

    let alertToEdit: DisasterAlert?

    @State private var title = ""
    @State private var description = ""
    @State private var selectedCategory = "flood"
    @State private var selectedSeverity = "Severe"
    @State private var isActive = true
    @State private var expirationHours = 48

    var isEditing: Bool { alertToEdit != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Alert Information") {
                    TextField("Alert Title (e.g. Flash Flood Warning)", text: $title)
                    TextField("Public advisory & instructions", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Emergency Category & Severity") {
                    Picker("Linked Emergency", selection: $selectedCategory) {
                        ForEach(data.categories) { cat in
                            Text(cat.title).tag(cat.id)
                        }
                    }

                    Picker("Severity Level", selection: $selectedSeverity) {
                        Text("Minor").tag("Minor")
                        Text("Moderate").tag("Moderate")
                        Text("Severe").tag("Severe")
                        Text("Extreme").tag("Extreme")
                    }
                    .pickerStyle(.segmented)
                }

                Section("Alert Status & Expiration") {
                    Toggle("Active Broadcast", isOn: $isActive)

                    Stepper(value: $expirationHours, in: 6...168, step: 6) {
                        Text("Expires in: \(expirationHours) hours")
                    }
                }

                if isEditing, let alert = alertToEdit {
                    Section {
                        Button(role: .destructive) {
                            disasterService.deleteAlert(id: alert.id)
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Label("Delete Alert", systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Disaster Alert" : "New Disaster Alert")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Broadcast") {
                        saveAlert()
                    }
                    .fontWeight(.bold)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let alert = alertToEdit {
                    title = alert.title
                    description = alert.description
                    selectedCategory = alert.categoryId
                    selectedSeverity = alert.severity
                    isActive = alert.isActive
                    let diff = Int(alert.expiresAt.timeIntervalSince(Date()) / 3600)
                    expirationHours = max(6, diff)
                }
            }
        }
    }

    private func saveAlert() {
        let expiresAt = Date().addingTimeInterval(Double(expirationHours * 3600))

        if let existing = alertToEdit {
            var updated = existing
            updated.title = title
            updated.description = description
            updated.categoryId = selectedCategory
            updated.severity = selectedSeverity
            updated.isActive = isActive
            updated.expiresAt = expiresAt
            disasterService.updateAlert(updated)
        } else {
            let newAlert = DisasterAlert(
                id: UUID().uuidString,
                title: title,
                description: description,
                categoryId: selectedCategory,
                severity: selectedSeverity,
                isActive: isActive,
                createdAt: Date(),
                expiresAt: expiresAt,
                createdBy: auth.userEmail
            )
            disasterService.createAlert(newAlert)
        }
        dismiss()
    }
}
