import SwiftUI
import UIKit

struct Finger: Identifiable, Equatable {
    let id: Int
    /// צבע פנוי מבין אלה שעל המסך
    var color: Int
    var point: CGPoint
}

/// גשר למגע מרובה של UIKit: מדווח על כל האצבעות שנמצאות כרגע על המסך
struct TouchPad: UIViewRepresentable {
    var onChange: ([Finger]) -> Void

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: TouchView, context: Context) { view.onChange = onChange }

    final class TouchView: UIView {
        var onChange: (([Finger]) -> Void)?
        private var active: [UITouch: Finger] = [:]
        private var nextID = 0

        override init(frame: CGRect) {
            super.init(frame: frame)
            isMultipleTouchEnabled = true
            backgroundColor = .clear
        }

        required init?(coder: NSCoder) { fatalError() }

        /// מבטל את מחוות שלוש האצבעות של המערכת (ביטול והדבקה)
        override var editingInteractionConfiguration: UIEditingInteractionConfiguration { .none }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches {
                let used = Set(active.values.map(\.color))
                let color = (0...active.count).first { !used.contains($0) } ?? 0
                active[touch] = Finger(id: nextID, color: color, point: touch.location(in: self))
                nextID += 1
            }
            report()
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches { active[touch]?.point = touch.location(in: self) }
            report()
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { remove(touches) }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { remove(touches) }

        private func remove(_ touches: Set<UITouch>) {
            for touch in touches { active[touch] = nil }
            report()
        }

        private func report() { onChange?(active.values.sorted { $0.id < $1.id }) }
    }
}
