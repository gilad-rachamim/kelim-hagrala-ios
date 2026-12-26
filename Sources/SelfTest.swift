#if DEBUG
import Foundation

/// מקור אקראיות קבוע לבדיקות (SplitMix64)
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

enum SelfTest {
    static func run() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) {
            print("\(ok ? "PASS" : "FAIL") \(name)")
            if !ok { failed += 1 }
        }
        var rng = SeededGenerator(state: 7)

        check("parse separators", Draw.parseNames("נועה, איתי\nתמר;יואב\tמאיה\r\n\n  ") == ["נועה", "איתי", "תמר", "יואב", "מאיה"])
        check("parse numbering", Draw.parseNames("1. נועה\n2) איתי\n- תמר\n• יואב") == ["נועה", "איתי", "תמר", "יואב"])
        check("parse limits", Draw.parseNames(Array(repeating: "א", count: 500).joined(separator: "\n")).count == Draw.maxNames)

        var winnersOK = true, teamsOK = true, wheelOK = true
        for count in 1...30 {
            for n in 1...5 {
                let w = Draw.pickWinners(count: count, n: n, using: &rng)
                if Set(w).count != min(n, count) || !w.allSatisfy({ (0..<count).contains($0) }) { winnersOK = false }
                let t = Draw.splitTeams(count: count, teams: n, using: &rng)
                let sizes = t.map(\.count)
                if t.flatMap({ $0 }).sorted() != Array(0..<count) || sizes.max()! - sizes.min()! > 1 { teamsOK = false }
            }
            var rotation = 0.0
            for winner in 0..<count {
                for offset in [0.05, 0.5, 0.95] {
                    let next = Draw.targetRotation(from: rotation, winner: winner, count: count, turns: 4, offset: offset)
                    if Draw.segment(atRotation: next, count: count) != winner || next - rotation < 1440 { wheelOK = false }
                    rotation = next
                }
            }
        }
        check("winners unique", winnersOK)
        check("teams balanced", teamsOK)
        check("wheel lands on winner", wheelOK)

        var hits = Array(repeating: 0, count: 5)
        var system = SystemRandomNumberGenerator()
        for _ in 0..<50_000 { hits[Draw.pickWinners(count: 5, n: 1, using: &system)[0]] += 1 }
        check("system fairness \(hits)", hits.allSatisfy { abs($0 - 10_000) < 600 })

        print(failed == 0 ? "SELFTEST OK" : "SELFTEST FAILED \(failed)")
        fflush(stdout)
        exit(failed == 0 ? 0 : 1)
    }
}
#endif
