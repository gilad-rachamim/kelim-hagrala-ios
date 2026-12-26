import XCTest
@testable import Hagrala

final class HagralaTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    func testParseNames() {
        XCTAssertEqual(Draw.parseNames("נועה, איתי\nתמר;יואב\tמאיה\r\n\n  "), ["נועה", "איתי", "תמר", "יואב", "מאיה"])
        XCTAssertEqual(Draw.parseNames("1. נועה\n2) איתי\n- תמר\n• יואב"), ["נועה", "איתי", "תמר", "יואב"])
        XCTAssertEqual(Draw.parseNames("\u{2068}נועה\u{2069}\n\u{200F}איתי"), ["נועה", "איתי"])
        XCTAssertEqual(Draw.parseNames("  \n,;\n"), [])
        XCTAssertEqual(Draw.parseNames(String(repeating: "א", count: 100)).first?.count, Draw.maxNameLength)
        XCTAssertEqual(Draw.parseNames(Array(repeating: "א", count: 500).joined(separator: "\n")).count, Draw.maxNames)
    }

    func testHebrewSingular() {
        XCTAssertEqual(Draw.namesLabel(1), "שם אחד")
        XCTAssertEqual(Draw.namesLabel(8), "8 שמות")
        XCTAssertEqual(Draw.fingersLabel(1), "אצבע אחת")
    }

    func testWinnersAndTeams() {
        var rng = SeededGenerator(state: 7)
        for count in 1...30 {
            for n in 1...5 {
                let w = Draw.pickWinners(count: count, n: n, using: &rng)
                XCTAssertEqual(Set(w).count, min(n, count))
                XCTAssertTrue(w.allSatisfy { (0..<count).contains($0) })
                let t = Draw.splitTeams(count: count, teams: n, using: &rng)
                XCTAssertEqual(t.count, min(n, count))
                XCTAssertEqual(t.flatMap { $0 }.sorted(), Array(0..<count))
                XCTAssertLessThanOrEqual(t.map(\.count).max()! - t.map(\.count).min()!, 1)
            }
        }
        XCTAssertEqual(Draw.pickWinners(count: 0, n: 1, using: &rng), [])
        XCTAssertEqual(Draw.splitTeams(count: 0, teams: 2, using: &rng), [])
    }

    func testWheelLandsOnWinnerAndIsFair() {
        for count in [2, 3, 7, 8, 61, 200] {
            var rotation = 0.0
            for winner in 0..<count {
                for offset in [0.12, 0.5, 0.88] {
                    let next = Draw.targetRotation(from: rotation, winner: winner, count: count, turns: 5, offset: offset)
                    XCTAssertEqual(Draw.segment(atRotation: next, count: count), winner)
                    XCTAssertGreaterThanOrEqual(next - rotation, 1800)
                    rotation = next
                }
            }
        }
        var hits = Array(repeating: 0, count: 5)
        var rng = SystemRandomNumberGenerator()
        for _ in 0..<50_000 { hits[Draw.pickWinners(count: 5, n: 1, using: &rng)[0]] += 1 }
        XCTAssertTrue(hits.allSatisfy { abs($0 - 10_000) < 600 }, "\(hits)")
    }

    @MainActor
    func testListStoreSavesAndDeletes() {
        let d = UserDefaults.standard
        d.removeObject(forKey: "lists")
        d.removeObject(forKey: "selected")
        let store = ListStore()
        XCTAssertEqual(store.selected.names, ListStore.example.names)
        let list = NameList(title: "כיתה", names: ["דוד", "משה"])
        store.upsert(list)
        XCTAssertEqual(ListStore().selected, list)
        XCTAssertEqual(ListStore().lists.count, 2)
        store.delete(IndexSet(integer: 1))
        XCTAssertEqual(store.lists.count, 1)
        XCTAssertEqual(store.selected.title, ListStore.example.title)
        store.delete(IndexSet(integer: 0))
        XCTAssertEqual(store.lists.count, 1, "מחיקת הרשימה האחרונה מחזירה דוגמה")
        XCTAssertEqual(store.selectedID, store.lists[0].id)
        d.removeObject(forKey: "lists")
        d.removeObject(forKey: "selected")
    }

    private func finger(_ id: Int) -> Finger { Finger(id: id, color: id, point: CGPoint(x: 50 * id, y: 50)) }

    @MainActor
    func testFingerModel() {
        let model = FingerModel()
        model.update([finger(0)])
        XCTAssertNil(model.countingSince, "אצבע אחת לא מתחילה")
        model.update([finger(0), finger(1), finger(2)])
        XCTAssertNotNil(model.countingSince)
        model.draw()
        guard case .winners(let ids) = model.result else { return XCTFail("אין תוצאה") }
        XCTAssertEqual(ids.count, 1)
        model.update([])
        XCTAssertNotNil(model.result, "התוצאה נשארת אחרי שמרימים")
        XCTAssertEqual(model.fingers.count, 3)
        model.update([finger(3)])
        XCTAssertNil(model.result, "נגיעה חדשה מתחילה מחדש")
        model.reset()
        model.splitting = true
        model.amount = 2
        model.update([finger(4), finger(5), finger(6), finger(7)])
        model.draw()
        guard case .teams(let groups) = model.result else { return XCTFail("אין קבוצות") }
        XCTAssertEqual(groups.map(\.count), [2, 2])
        model.reset()
        XCTAssertTrue(model.fingers.isEmpty)
    }

    @MainActor
    func testCountdownDrawsByItself() async throws {
        let model = FingerModel()
        model.update([finger(0), finger(1)])
        try await Task.sleep(nanoseconds: 4_500_000_000)
        XCTAssertNotNil(model.result)
    }
}
