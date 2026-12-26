import SwiftUI

struct WheelScreen: View {
    @EnvironmentObject private var store: ListStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("removeWinner") private var removeWinner = false
    @State private var rotation = 0.0
    @State private var spinning = false
    /// מקומות ברשימה שכבר נבחרו והוצאו מהסבב (הרשימה השמורה לא משתנה)
    @State private var removed: Set<Int> = []
    @State private var winner: Int?
    @State private var showLists = false

    private var remaining: [Int] { store.selected.names.indices.filter { !removed.contains($0) } }
    private var labels: [String] { remaining.map { store.selected.names[$0] } }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            let layout = wide ? AnyLayout(HStackLayout(spacing: 20)) : AnyLayout(VStackLayout(spacing: 12))
            layout {
                wheel.frame(maxWidth: .infinity, maxHeight: .infinity)
                controls.frame(maxWidth: wide ? 300 : .infinity)
            }
        }
        .overlay { if let winner, winner < store.selected.names.count { resultCard(store.selected.names[winner]) } }
        .sheet(isPresented: $showLists) {
            ListsView()
                .environment(\.layoutDirection, .rightToLeft)
        }
        .onChange(of: store.selected) { _, _ in
            removed = []
            winner = nil
        }
        .onAppear {
            if Demo.screen == "result" {
                rotation = Draw.targetRotation(from: 0, winner: 2, count: labels.count, turns: 0, offset: 0.5)
                winner = 2
            }
            if Demo.screen == "lists" { showLists = true }
        }
    }

    private var wheel: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                WheelFace(labels: labels)
                    .rotationEffect(.degrees(rotation))
                Circle().fill(.white).frame(width: side * 0.17, height: side * 0.17)
                Circle().fill(Palette.deep).frame(width: side * 0.09, height: side * 0.09)
                Needle()
                    .fill(.white)
                    .overlay(Needle().stroke(Palette.deep, lineWidth: 3))
                    .frame(width: side * 0.11, height: side * 0.13)
                    .offset(y: -side / 2 + side * 0.055)
            }
            .frame(width: side, height: side)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
            .contentShape(Circle())
            .onTapGesture { spin() }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel("גלגל עם \(Draw.namesLabel(labels.count))")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { spin() }
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Button {
                showLists = true
            } label: {
                HStack {
                    Image(systemName: "list.bullet")
                    Text(verbatim: "\(store.selected.title) · \(Draw.namesLabel(labels.count))")
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    Spacer()
                    Text("עריכה").bold()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .background(.white.opacity(0.18), in: Capsule())
            }

            Toggle("להוציא את מי שנבחר", isOn: $removeWinner)
                .foregroundStyle(.white)
                .tint(Palette.yellow)
                .padding(.horizontal, 16)

            if !removed.isEmpty {
                Button("להחזיר את כולם (\(removed.count) בחוץ)") { removed = [] }
                    .foregroundStyle(Palette.yellow)
                    .frame(minHeight: 36)
            }

            Button(labels.count < 2 ? "צריך לפחות שני שמות" : "לסובב") { spin() }
                .buttonStyle(BigButtonStyle())
                .disabled(labels.count < 2 || spinning)

            Text("מיזם הכלים של גילעד רחמים")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.75))
        }
        .disabled(spinning)
    }

    private func resultCard(_ name: String) -> some View {
        ZStack {
            // ההכהיה חורגת מגבולות המסך, כדי לכסות גם את הכותרת
            Color.black.opacity(0.55).padding(-300)
            VStack(spacing: 16) {
                Text("הגלגל בחר")
                    .font(.headline)
                    .foregroundStyle(Palette.purple)
                Text(name)
                    .font(.system(size: 52, weight: .black, design: .rounded))
                    .foregroundStyle(Palette.deep)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.4)
                    .lineLimit(2)
                ShareLink(item: Draw.wheelShareText(winner: name, listName: store.selected.title)) {
                    Label("שיתוף התוצאה", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(BigButtonStyle())
                Button("סגירה") { closeResult() }
                    .font(.headline)
                    .foregroundStyle(Palette.purple)
                    .frame(minWidth: 120, minHeight: 44)
            }
            .padding(24)
            .frame(maxWidth: 360)
            .background(.white, in: RoundedRectangle(cornerRadius: 28))
            .padding(8)
        }
        .accessibilityAddTraits(.isModal)
    }

    private func closeResult() {
        if removeWinner, let winner { removed.insert(winner) }
        winner = nil
    }

    private func spin() {
        let pool = remaining
        guard pool.count >= 2, !spinning, winner == nil else { return }
        spinning = true
        var rng = SystemRandomNumberGenerator()
        let pick = Draw.pickWinners(count: pool.count, n: 1, using: &rng)[0]
        let start = rotation
        let end = Draw.targetRotation(from: start, winner: pick, count: pool.count,
                                      turns: reduceMotion ? 1 : Int.random(in: 5...7, using: &rng),
                                      offset: Double.random(in: 0.12...0.88, using: &rng))
        let duration = reduceMotion ? 1.2 : 4.5
        Haptics.thud()
        Task { @MainActor in
            let began = Date()
            var last = Draw.segment(atRotation: start, count: pool.count)
            while true {
                let t = min(1, Date().timeIntervalSince(began) / duration)
                // האטה הדרגתית
                rotation = start + (end - start) * (1 - pow(1 - t, 4))
                let current = Draw.segment(atRotation: rotation, count: pool.count)
                if current != last {
                    last = current
                    Haptics.tick()
                }
                if t >= 1 { break }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
            try? await Task.sleep(nanoseconds: 350_000_000)
            Haptics.success()
            spinning = false
            winner = pool[pick]
        }
    }
}

struct Needle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct WheelFace: View {
    let labels: [String]

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = side / 2 - 8
            context.fill(Path(ellipseIn: CGRect(x: center.x - radius - 8, y: center.y - radius - 8,
                                                width: (radius + 8) * 2, height: (radius + 8) * 2)),
                         with: .color(.white))
            let count = max(labels.count, 1)
            let sweep = 360 / Double(count)
            let colors = Palette.wheel
            for i in 0..<count {
                var color = colors[i % colors.count]
                // שהפלח האחרון לא יהיה באותו צבע כמו הראשון
                if i == count - 1 && count > 1 && i % colors.count == 0 { color = colors[1] }
                var slice = Path()
                if count == 1 {
                    slice.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                } else {
                    slice.move(to: center)
                    slice.addArc(center: center, radius: radius,
                                 startAngle: .degrees(-90 + Double(i) * sweep),
                                 endAngle: .degrees(-90 + Double(i + 1) * sweep), clockwise: false)
                    slice.closeSubpath()
                }
                context.fill(slice, with: .color(color))
                context.stroke(slice, with: .color(.white), lineWidth: count > 60 ? 0.5 : 2)

                // ברשימות ארוכות מאוד השמות לא קריאים, ולכן הם מוסתרים
                guard i < labels.count, count <= 60 else { continue }
                let fontSize = max(8, min(20, radius * sweep * .pi / 180 * 0.42))
                let limit = fontSize > 15 ? 11 : 14
                let name = labels[i].count > limit ? String(labels[i].prefix(limit - 1)) + "…" : labels[i]
                var label = context
                label.translateBy(x: center.x, y: center.y)
                let middle = -90 + (Double(i) + 0.5) * sweep
                label.rotate(by: .degrees(middle))
                label.draw(Text(verbatim: name).font(.system(size: fontSize, weight: .heavy)).foregroundColor(Palette.deep),
                           at: CGPoint(x: radius * 0.62, y: 0))
            }
        }
    }
}
