import SwiftUI

enum Paper {
    static let background = Color(UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.11, green: 0.10, blue: 0.09, alpha: 1)
            : UIColor(red: 0.96, green: 0.94, blue: 0.89, alpha: 1)
    })
    static let card = Color(UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.17, green: 0.16, blue: 0.14, alpha: 1)
            : UIColor(red: 1.00, green: 0.99, blue: 0.96, alpha: 1)
    })
    static let ink = Color(UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.92, green: 0.89, blue: 0.82, alpha: 1)
            : UIColor(red: 0.20, green: 0.17, blue: 0.13, alpha: 1)
    })
    static let accent = Color(red: 0.72, green: 0.25, blue: 0.18)
    static let line = Color.primary.opacity(0.08)
}

struct GlassCapsule: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }
}

extension View {
    func glassCapsule() -> some View { modifier(GlassCapsule()) }
}

extension Date {
    var noteStamp: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        if Calendar.current.isDateInToday(self) { f.dateFormat = "今天 HH:mm" }
        else if Calendar.current.isDateInYesterday(self) { f.dateFormat = "昨天 HH:mm" }
        else { f.dateFormat = "M月d日 HH:mm" }
        return f.string(from: self)
    }
}
