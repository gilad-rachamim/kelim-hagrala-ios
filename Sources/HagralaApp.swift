import SwiftUI

@main
struct HagralaApp: App {
    @StateObject private var store = ListStore()

    init() {
        #if DEBUG
        // בדיקות ענן: מתחילים בלי מצב שמור
        if ProcessInfo.processInfo.environment["UITEST_RESET"] == "1", let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        if ProcessInfo.processInfo.arguments.contains("-selftest") { SelfTest.run() }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.light)
        }
    }
}

/// ארגומנטים להדגמה בסימולטור (רק בבניית בדיקה)
enum Demo {
    static var screen: String {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "demo") ?? ""
        #else
        return ""
        #endif
    }
}

enum Palette {
    static let purple = Color(red: 0.42, green: 0.13, blue: 0.80)
    static let deep = Color(red: 0.20, green: 0.05, blue: 0.43)
    static let yellow = Color(red: 1.0, green: 0.81, blue: 0.08)
    static let background = LinearGradient(colors: [purple, deep], startPoint: .top, endPoint: .bottom)
    /// צבעי פלחים ואצבעות; הטקסט עליהם תמיד כהה
    static let wheel: [Color] = [
        yellow,
        Color(red: 1.0, green: 0.52, blue: 0.66),
        Color(red: 0.30, green: 0.85, blue: 0.82),
        Color(red: 0.76, green: 0.62, blue: 1.0),
        Color(red: 1.0, green: 0.62, blue: 0.25),
        Color(red: 0.62, green: 0.90, blue: 0.40)
    ]
}

struct BigButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2.weight(.heavy))
            .foregroundStyle(Palette.deep)
            // בטקסט גדול: עד שתי שורות ומקטינים, במקום לחתוך
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Palette.yellow, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
    }
}

enum Mode: String, CaseIterable {
    case wheel, fingers
    var title: String { self == .wheel ? "גלגל" : "אצבעות" }
}

struct RootView: View {
    @AppStorage("seenGuide") private var seenGuide = false
    @AppStorage("mode") private var modeRaw = Mode.wheel.rawValue
    @State private var showGuide = false

    private var mode: Mode {
        if Demo.screen.hasPrefix("fingers") { return .fingers }
        if !Demo.screen.isEmpty { return .wheel }
        return Mode(rawValue: modeRaw) ?? .wheel
    }

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            VStack(spacing: 8) {
                header
                if mode == .wheel { WheelScreen() } else { FingersScreen() }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .fullScreenCover(isPresented: $showGuide) {
            GuideView {
                seenGuide = true
                showGuide = false
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .onAppear { if !seenGuide { showGuide = true } }
        .defersSystemGestures(on: mode == .fingers ? .all : [])
    }

    private var header: some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                ForEach(Mode.allCases, id: \.self) { item in
                    Button {
                        modeRaw = item.rawValue
                    } label: {
                        Text(item.title)
                            .font(.headline)
                            .foregroundStyle(mode == item ? Palette.deep : .white)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(mode == item ? Color.white : .clear, in: Capsule())
                    }
                    .accessibilityAddTraits(mode == item ? .isSelected : [])
                }
            }
            .padding(4)
            .background(.white.opacity(0.18), in: Capsule())

            Button {
                showGuide = true
            } label: {
                Image(systemName: "questionmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.white)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("הדרכה")
        }
    }
}
