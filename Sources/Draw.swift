import Foundation

/// לוגיקת ההגרלה: פונקציות טהורות בלבד. מקור האקראיות מוזרק כדי שאפשר לבדוק אותן.
enum Draw {
    static let maxNames = 200
    static let maxNameLength = 40

    static func namesLabel(_ n: Int) -> String { n == 1 ? "שם אחד" : "\(n) שמות" }

    static func fingersLabel(_ n: Int) -> String { n == 1 ? "אצבע אחת" : "\(n) אצבעות" }

    /// מפרק טקסט מודבק לשמות: שורה, פסיק, נקודה-פסיק או טאב. מוריד מספור ותבליטים.
    static func parseNames(_ text: String) -> [String] {
        let separators = CharacterSet.newlines.union(CharacterSet(charactersIn: ",;\t"))
        let invisible = CharacterSet(charactersIn: "\u{200E}\u{200F}\u{202A}\u{202B}\u{202C}\u{2066}\u{2067}\u{2068}\u{2069}")
        var result: [String] = []
        for piece in text.components(separatedBy: separators) {
            var name = String(String.UnicodeScalarView(piece.unicodeScalars.filter { !invisible.contains($0) }))
            name = name.trimmingCharacters(in: .whitespaces)
            if let range = name.range(of: #"^(\d{1,3}[.)](\s+|$)|[-•*]\s*)"#, options: .regularExpression) {
                name.removeSubrange(range)
            }
            name = name.trimmingCharacters(in: .whitespaces)
            if name.isEmpty { continue }
            result.append(String(name.prefix(maxNameLength)))
            if result.count == maxNames { break }
        }
        return result
    }

    /// בוחר n אינדקסים שונים מתוך 0..<count, בהסתברות שווה.
    static func pickWinners<G: RandomNumberGenerator>(count: Int, n: Int, using rng: inout G) -> [Int] {
        guard count > 0, n > 0 else { return [] }
        return Array(Array(0..<count).shuffled(using: &rng).prefix(min(n, count)))
    }

    /// מחלק 0..<count לקבוצות בגודל כמעט שווה (הפרש של אחד לכל היותר).
    static func splitTeams<G: RandomNumberGenerator>(count: Int, teams: Int, using rng: inout G) -> [[Int]] {
        guard count > 0, teams > 0 else { return [] }
        let k = min(teams, count)
        var groups = Array(repeating: [Int](), count: k)
        // סדר הקבוצות מעורבב, כדי שגם הקבוצה הגדולה יותר תהיה אקראית
        let order = Array(0..<k).shuffled(using: &rng)
        for (position, item) in Array(0..<count).shuffled(using: &rng).enumerated() {
            groups[order[position % k]].append(item)
        }
        return groups
    }

    /// הפלח שמתחת למחט (בשעה 12). הזווית במעלות, עם כיוון השעון.
    static func segment(atRotation rotation: Double, count: Int) -> Int {
        guard count > 0 else { return 0 }
        var angle = (-rotation).truncatingRemainder(dividingBy: 360)
        if angle < 0 { angle += 360 }
        return min(count - 1, Int(angle / (360 / Double(count))))
    }

    /// זווית הסיום שמביאה את הפלח winner אל המחט. offset הוא המקום בתוך הפלח (0...1).
    static func targetRotation(from current: Double, winner: Int, count: Int, turns: Int, offset: Double) -> Double {
        let sweep = 360 / Double(max(count, 1))
        let angle = (Double(winner) + offset) * sweep
        var delta = (-angle - current).truncatingRemainder(dividingBy: 360)
        if delta < 0 { delta += 360 }
        return current + Double(turns) * 360 + delta
    }

    static func wheelShareText(winner: String, listName: String) -> String {
        "הגלגל בחר: \(winner)\nמתוך הרשימה \"\(listName)\"\nהוגרל באפליקציית \"הגרלה\""
    }

    static func teamsShareText(_ teams: [[String]]) -> String {
        let lines = teams.enumerated().map { "קבוצה \($0.offset + 1): \($0.element.joined(separator: ", "))" }
        return (["החלוקה לקבוצות:"] + lines + ["הוגרל באפליקציית \"הגרלה\""]).joined(separator: "\n")
    }
}
