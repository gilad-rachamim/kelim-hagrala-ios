import Foundation

struct NameList: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var names: [String]
}

/// רשימות השמות נשמרות במכשיר בלבד
@MainActor
final class ListStore: ObservableObject {
    @Published var lists: [NameList] { didSet { save() } }
    @Published var selectedID: UUID { didSet { UserDefaults.standard.set(selectedID.uuidString, forKey: "selected") } }

    static let example = NameList(title: "דוגמה", names: ["נועה", "איתי", "תמר", "יואב", "מאיה", "אורי", "שירה", "דניאל"])

    init() {
        let defaults = UserDefaults.standard
        let saved = defaults.data(forKey: "lists").flatMap { try? JSONDecoder().decode([NameList].self, from: $0) } ?? []
        let all = saved.isEmpty ? [Self.example] : saved
        lists = all
        let stored = defaults.string(forKey: "selected").flatMap(UUID.init(uuidString:))
        selectedID = all.first { $0.id == stored }?.id ?? all[0].id
    }

    var selected: NameList { lists.first { $0.id == selectedID } ?? lists.first ?? Self.example }

    func upsert(_ list: NameList) {
        if let i = lists.firstIndex(where: { $0.id == list.id }) { lists[i] = list } else { lists.append(list) }
        selectedID = list.id
    }

    func delete(_ offsets: IndexSet) {
        lists.remove(atOffsets: offsets)
        if lists.isEmpty { lists = [Self.example] }
        if !lists.contains(where: { $0.id == selectedID }) { selectedID = lists[0].id }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(lists) { UserDefaults.standard.set(data, forKey: "lists") }
    }
}
