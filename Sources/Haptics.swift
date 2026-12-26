import UIKit

@MainActor
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let notice = UINotificationFeedbackGenerator()

    static func tick(_ intensity: CGFloat = 0.8) { light.impactOccurred(intensity: intensity) }
    static func thud() { heavy.impactOccurred() }
    static func success() { notice.notificationOccurred(.success) }
}
