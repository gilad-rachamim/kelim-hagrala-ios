import SwiftUI

struct GuideView: View {
    let done: () -> Void
    @State private var page = 0

    private let pages: [(icon: String, title: String, body: String)] = [
        ("chart.pie.fill", "גלגל שמות",
         "מדביקים רשימת שמות, שומרים אותה ומסובבים. אפשר להוציא את מי שכבר נבחר, עד שמגיעים לכולם."),
        ("hand.raised.fingers.spread.fill", "אצבעות על המסך",
         "כל אחד מניח אצבע ומחכה. הטבעות מתכווצות, והטלפון רוטט ובוחר. אפשר גם לחלק לקבוצות."),
        ("checkmark.seal.fill", "הוגן וחופשי",
         "הבחירה אקראית לגמרי, של מערכת הטלפון. בחינם, בלי פרסומות, בלי הרשמה ובלי אינטרנט.\n\nמיזם הכלים של גילעד רחמים")
    ]

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            VStack(spacing: 16) {
                HStack {
                    Spacer()
                    Button("דלג", action: done)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(minWidth: 60, minHeight: 44)
                }
                ScrollView {
                    VStack(spacing: 24) {
                        Image(systemName: pages[page].icon)
                            .font(.system(size: 96))
                            .foregroundStyle(Palette.yellow)
                            .accessibilityHidden(true)
                        Text(pages[page].title)
                            .font(.largeTitle.weight(.black))
                        Text(pages[page].body)
                            .font(.title3)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 60)
                }
                HStack(spacing: 8) {
                    ForEach(pages.indices, id: \.self) { i in
                        Capsule().fill(i == page ? Palette.yellow : .white.opacity(0.35))
                            .frame(width: i == page ? 28 : 8, height: 8)
                    }
                }
                .accessibilityHidden(true)
                Button(page == pages.count - 1 ? "מתחילים" : "הבא") {
                    if page == pages.count - 1 { done() } else { page += 1 }
                }
                .buttonStyle(BigButtonStyle())
            }
            .padding(24)
        }
    }
}
