import Foundation

struct ChecklistItem: Codable, Identifiable, Equatable {
    let id: String
    var title: String
    var isCompleted: Bool
    var categoryId: String // e.g. "flood", "cyclone", "fire", "earthquake", "lightning", "road", "firstaid", "general"
    var createdAt: Date

    init(id: String, title: String, isCompleted: Bool = false, categoryId: String = "general", createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.categoryId = categoryId
        self.createdAt = createdAt
    }

    enum CodingKeys: String, CodingKey {
        case id, title, isCompleted, categoryId, createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        categoryId = try container.decodeIfPresent(String.self, forKey: .categoryId) ?? "general"
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    static let defaultItems: [ChecklistItem] = [
        // General Survival Kit
        ChecklistItem(id: "gen-1", title: "Clean drinking water (3-day supply per person)", isCompleted: false, categoryId: "general"),
        ChecklistItem(id: "gen-2", title: "Non-perishable food (biscuits, flattened rice, canned items)", isCompleted: false, categoryId: "general"),
        ChecklistItem(id: "gen-3", title: "Battery-powered flashlight & spare batteries", isCompleted: false, categoryId: "general"),
        ChecklistItem(id: "gen-4", title: "Portable power bank (fully charged)", isCompleted: false, categoryId: "general"),
        ChecklistItem(id: "gen-5", title: "First aid kit with antiseptics & bandaging", isCompleted: false, categoryId: "general"),
        ChecklistItem(id: "gen-6", title: "Waterproof pouch for NID, passport & property deeds", isCompleted: false, categoryId: "general"),
        ChecklistItem(id: "gen-7", title: "Whistle to signal rescue teams", isCompleted: false, categoryId: "general"),
        ChecklistItem(id: "gen-8", title: "Cash in small notes (ATMs will not work in blackouts)", isCompleted: false, categoryId: "general"),

        // Flood Preparedness
        ChecklistItem(id: "fld-1", title: "Store sandbags / door flood barriers for low entryways", isCompleted: false, categoryId: "flood"),
        ChecklistItem(id: "fld-2", title: "Elevate critical electronics & heavy appliances", isCompleted: false, categoryId: "flood"),
        ChecklistItem(id: "fld-3", title: "Identify highest nearby flood shelter & elevated route", isCompleted: false, categoryId: "flood"),
        ChecklistItem(id: "fld-4", title: "Stock water purification tablets & ORS saline", isCompleted: false, categoryId: "flood"),
        ChecklistItem(id: "fld-5", title: "Keep a sturdy wooden walking stick for testing water depth", isCompleted: false, categoryId: "flood"),

        // Cyclone & Storm Preparedness
        ChecklistItem(id: "cyc-1", title: "Inspect and securely fasten tin roof sheets & window latches", isCompleted: false, categoryId: "cyclone"),
        ChecklistItem(id: "cyc-2", title: "Trim weak tree branches hanging over roof / power lines", isCompleted: false, categoryId: "cyclone"),
        ChecklistItem(id: "cyc-3", title: "Locate designated cyclone shelter & know signal codes (1-10)", isCompleted: false, categoryId: "cyclone"),
        ChecklistItem(id: "cyc-4", title: "Secure outdoor loose items, water tanks & livestock shelters", isCompleted: false, categoryId: "cyclone"),
        ChecklistItem(id: "cyc-5", title: "Keep a portable battery-operated radio tuned to alerts", isCompleted: false, categoryId: "cyclone"),

        // Fire Emergency Preparedness
        ChecklistItem(id: "fir-1", title: "Keep an ABC dry powder fire extinguisher on each level", isCompleted: false, categoryId: "fire"),
        ChecklistItem(id: "fir-2", title: "Identify and keep two clear escape routes from every room", isCompleted: false, categoryId: "fire"),
        ChecklistItem(id: "fir-3", title: "Check gas regulator pipe & LPG cylinder valves for leaks", isCompleted: false, categoryId: "fire"),
        ChecklistItem(id: "fir-4", title: "Keep a fire blanket or heavy wool blanket in kitchen", isCompleted: false, categoryId: "fire"),
        ChecklistItem(id: "fir-5", title: "Practice home fire evacuation drill with family members", isCompleted: false, categoryId: "fire"),

        // Earthquake Preparedness
        ChecklistItem(id: "eq-1", title: "Anchor tall wardrobes, bookcases & wall mirrors firmly", isCompleted: false, categoryId: "earthquake"),
        ChecklistItem(id: "eq-2", title: "Identify sturdy tables / drop-cover spots in every room", isCompleted: false, categoryId: "earthquake"),
        ChecklistItem(id: "eq-3", title: "Know how to immediately turn off main gas line & electrical breaker", isCompleted: false, categoryId: "earthquake"),
        ChecklistItem(id: "eq-4", title: "Place heavy breakable items on bottom shelves", isCompleted: false, categoryId: "earthquake"),
        ChecklistItem(id: "eq-5", title: "Keep sturdy shoes & heavy-duty gloves beside bed", isCompleted: false, categoryId: "earthquake"),

        // Lightning & Thunderstorm Preparedness
        ChecklistItem(id: "lgt-1", title: "Install building lightning surge protection / arrester", isCompleted: false, categoryId: "lightning"),
        ChecklistItem(id: "lgt-2", title: "Unplug computers, TVs & air conditioners before storm hits", isCompleted: false, categoryId: "lightning"),
        ChecklistItem(id: "lgt-3", title: "Identify a pucca concrete shelter away from open fields & tin roofs", isCompleted: false, categoryId: "lightning"),

        // Road Accident Preparedness
        ChecklistItem(id: "rd-1", title: "Carry reflective red warning triangle & high-vis vest in car", isCompleted: false, categoryId: "road"),
        ChecklistItem(id: "rd-2", title: "Keep seatbelt emergency cutter & glass breaker in glove compartment", isCompleted: false, categoryId: "road"),
        ChecklistItem(id: "rd-3", title: "Store a trauma dressing kit & paramedic emergency number in vehicle", isCompleted: false, categoryId: "road"),

        // First Aid Preparedness
        ChecklistItem(id: "fa-1", title: "Stock sterile gauze pads, roller bandages & medical tape", isCompleted: false, categoryId: "firstaid"),
        ChecklistItem(id: "fa-2", title: "Keep antiseptic solution (Povidone-iodine / Savlon) & wipes", isCompleted: false, categoryId: "firstaid"),
        ChecklistItem(id: "fa-3", title: "Burn cooling gel / dressing & paracetamol tablets", isCompleted: false, categoryId: "firstaid"),
        ChecklistItem(id: "fa-4", title: "Digital thermometer, medical shears & CPR pocket mask", isCompleted: false, categoryId: "firstaid")
    ]
}
