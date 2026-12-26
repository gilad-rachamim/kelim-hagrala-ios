import SwiftUI

enum FingerResult: Equatable {
    case winners([Int])
    case teams([[Int]])
}

@MainActor
final class FingerModel: ObservableObject {
    /// אייפון מזהה עד חמש אצבעות בו זמנית
    static let maxFingers = 5
    static let countdown = 3.0

    @Published var fingers: [Finger] = []
    @Published var result: FingerResult?
    @Published var countingSince: Date?
    var splitting = false
    var amount = 1
    private var task: Task<Void, Never>?

    var needed: Int { splitting ? amount : amount + 1 }

    func update(_ touched: [Finger]) {
        // אחרי תוצאה העיגולים נשארים על המסך; נגיעה חדשה (אחרי שהורידו הכל) מתחילה מחדש
        if result != nil {
            guard !touched.isEmpty, touched.allSatisfy({ t in !fingers.contains { $0.id == t.id } }) else { return }
            result = nil
        }
        let changed = touched.map(\.id) != fingers.map(\.id)
        fingers = touched
        if changed {
            if !touched.isEmpty { Haptics.tick(1) }
            restart()
        }
    }

    func reset() {
        task?.cancel()
        fingers = []
        result = nil
        countingSince = nil
    }

    private func restart() {
        task?.cancel()
        countingSince = nil
        guard fingers.count >= needed else { return }
        countingSince = Date()
        task = Task { [weak self] in
            // פעימות שהולכות ומתקרבות
            for pause in [0.6, 0.55, 0.5, 0.4, 0.35, 0.25, 0.2, 0.15] {
                try? await Task.sleep(nanoseconds: UInt64(pause * 1_000_000_000))
                if Task.isCancelled { return }
                Haptics.tick()
            }
            self?.draw()
        }
    }

    func draw() {
        var rng = SystemRandomNumberGenerator()
        let ids = fingers.map(\.id)
        if splitting {
            result = .teams(Draw.splitTeams(count: ids.count, teams: amount, using: &rng).map { $0.map { ids[$0] } })
        } else {
            result = .winners(Draw.pickWinners(count: ids.count, n: amount, using: &rng).map { ids[$0] })
        }
        countingSince = nil
        Haptics.success()
        Haptics.thud()
    }
}

struct FingersScreen: View {
    @AppStorage("splitting") private var splitting = false
    @AppStorage("winnerCount") private var winnerCount = 1
    @AppStorage("teamCount") private var teamCount = 2
    @StateObject private var model = FingerModel()

    var body: some View {
        VStack(spacing: 10) {
            settings
            board
            footer
        }
        .onAppear {
            apply()
            demo()
        }
        .onChange(of: splitting) { _, _ in apply() }
        .onChange(of: winnerCount) { _, _ in apply() }
        .onChange(of: teamCount) { _, _ in apply() }
        .onDisappear { model.reset() }
    }

    private var isSplitting: Bool { Demo.screen == "fingersTeams" || (Demo.screen.isEmpty && splitting) }

    private func apply() {
        model.reset()
        model.splitting = isSplitting
        model.amount = isSplitting ? teamCount : winnerCount
    }

    private var settings: some View {
        HStack(spacing: 10) {
            Menu {
                Button("לבחור מי נבחר") { splitting = false }
                Button("לחלק לקבוצות") { splitting = true }
            } label: {
                chip(isSplitting ? "חלוקה לקבוצות" : "בחירה", icon: "chevron.down")
            }
            Menu {
                if isSplitting {
                    ForEach(2...4, id: \.self) { n in Button("\(n) קבוצות") { teamCount = n } }
                } else {
                    ForEach(1...4, id: \.self) { n in Button(n == 1 ? "נבחר אחד" : "\(n) נבחרים") { winnerCount = n } }
                }
            } label: {
                chip(isSplitting ? "\(teamCount) קבוצות" : (winnerCount == 1 ? "נבחר אחד" : "\(winnerCount) נבחרים"),
                     icon: "chevron.down")
            }
        }
    }

    private func chip(_ text: String, icon: String) -> some View {
        HStack {
            Text(verbatim: text).bold()
            Image(systemName: icon)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 46)
        .background(.white.opacity(0.18), in: Capsule())
    }

    private var board: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28)
                .fill(.black.opacity(0.28))
            if model.fingers.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "hand.point.up.left.fill").font(.system(size: 64))
                    Text("כל אחד שם אצבע כאן")
                        .font(.title2.bold())
                    Text(verbatim: "צריך לפחות \(model.needed), ועד \(FingerModel.maxFingers). ההגרלה מתחילה לבד.")
                        .font(.subheadline)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding()
                .environment(\.layoutDirection, .rightToLeft)
            }
            TimelineView(.animation(paused: model.countingSince == nil)) { timeline in
                let progress = model.countingSince.map {
                    min(1, max(0, timeline.date.timeIntervalSince($0) / FingerModel.countdown))
                } ?? 0
                ZStack {
                    ForEach(model.fingers) { finger in
                        ring(finger, progress: progress).position(finger.point)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .allowsHitTesting(false)
            TouchPad { model.update($0) }
                .accessibilityLabel("משטח לאצבעות")
                .accessibilityAddTraits(.allowsDirectInteraction)
        }
        // קואורדינטות המגע הן משמאל לימין
        .environment(\.layoutDirection, .leftToRight)
        .clipShape(RoundedRectangle(cornerRadius: 28))
    }

    /// טבעות שמתכווצות סביב האצבע בזמן הספירה, ונשארות רק סביב מי שנבחר
    private func ring(_ finger: Finger, progress: Double) -> some View {
        var color = Palette.wheel[finger.color % Palette.wheel.count]
        var chosen = false
        var dimmed = false
        var tag = ""
        switch model.result {
        case .winners(let ids):
            chosen = ids.contains(finger.id)
            dimmed = !chosen
        case .teams(let groups):
            if let team = groups.firstIndex(where: { $0.contains(finger.id) }) {
                color = Palette.wheel[team % Palette.wheel.count]
                tag = "\(team + 1)"
                chosen = true
            }
        case nil:
            break
        }
        let waiting = model.result == nil
        return ZStack {
            if waiting {
                ForEach(1..<3) { k in
                    Circle()
                        .stroke(color.opacity(0.55), lineWidth: 4)
                        .frame(width: 118 + CGFloat(k) * 46 * (1 - progress), height: 118 + CGFloat(k) * 46 * (1 - progress))
                }
            }
            Circle().stroke(color, lineWidth: 12).frame(width: 112, height: 112)
            if chosen {
                Circle().fill(color.opacity(0.9)).frame(width: 100, height: 100)
                Image(systemName: "star.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Palette.deep)
                    .opacity(tag.isEmpty ? 1 : 0)
                // המספר מוצג מעל האצבע כדי שלא תסתיר אותו
                if !tag.isEmpty {
                    Text(verbatim: tag)
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(Palette.deep)
                        .frame(width: 48, height: 48)
                        .background(color, in: Circle())
                        .overlay(Circle().stroke(.white, lineWidth: 3))
                        .offset(y: -78)
                }
            }
        }
        .opacity(dimmed ? 0.2 : 1)
        .scaleEffect(chosen && tag.isEmpty ? 1.3 : 1)
        .animation(.spring(duration: 0.4), value: model.result)
    }

    private var footer: some View {
        Group {
            if let result = model.result {
                HStack(spacing: 10) {
                    ShareLink(item: shareText(result)) {
                        Label("שיתוף", systemImage: "square.and.arrow.up")
                    }
                    Button("עוד סיבוב") { model.reset() }
                }
                .buttonStyle(BigButtonStyle())
            } else {
                Text(verbatim: model.countingSince != nil ? "לא להרים את האצבעות..."
                     : (model.fingers.isEmpty ? "מיזם הכלים של גילעד רחמים"
                        : "\(Draw.fingersLabel(model.fingers.count)). צריך לפחות \(model.needed)."))
                    .font(.headline)
                    .foregroundStyle(.white)
            }
        }
        .frame(minHeight: 58)
    }

    /// באצבעות אין שמות, ולכן השיתוף מתאר את התוצאה לפי צבע העיגול או גודל הקבוצות
    private func shareText(_ result: FingerResult) -> String {
        let names = ["צהוב", "ורוד", "טורקיז", "סגול", "כתום", "ירוק"]
        let end = "\nהוגרל באפליקציית \"הגרלה\""
        switch result {
        case .winners(let ids):
            let colors = model.fingers.filter { ids.contains($0.id) }.map { names[$0.color % names.count] }
            return "הגרלה באצבעות, \(model.fingers.count) משתתפים. נבחרו העיגולים בצבע: \(colors.joined(separator: ", "))" + end
        case .teams(let groups):
            let sizes = groups.enumerated().map { "קבוצה \($0.offset + 1): \($0.element.count)" }
            return "חלוקה לקבוצות באצבעות, \(model.fingers.count) משתתפים. \(sizes.joined(separator: ", "))" + end
        }
    }

    /// אצבעות מדומות לצילום מסך בסימולטור
    private func demo() {
        guard Demo.screen.hasPrefix("fingers") else { return }
        let points = [CGPoint(x: 90, y: 130), CGPoint(x: 265, y: 190), CGPoint(x: 120, y: 340), CGPoint(x: 260, y: 410)]
        model.fingers = points.enumerated().map { Finger(id: $0.offset, color: $0.offset, point: $0.element) }
        if Demo.screen == "fingers" {
            model.countingSince = Date().addingTimeInterval(3600)
        } else {
            model.draw()
        }
    }
}
