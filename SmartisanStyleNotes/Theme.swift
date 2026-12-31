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

/// 全 App 统一动效节奏（Bézier Easing 思想：一条自定义贝塞尔曲线打天下，
/// 弹簧只用在需要回弹的地方）。参考 halfxai 推荐的 8 个开源 UI 动效库，
/// 全部用 SwiftUI 原生等价实现，不引入 React 库。
enum Motion {
    /// 自定义贝塞尔缓动：快起步、长减速（easeOutExpo 风格），文字入场/数字滚动用。
    static let ease = Animation.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.38)
    /// 柔和贝塞尔：状态淡入淡出用。
    static let gentle = Animation.timingCurve(0.4, 0.0, 0.2, 1.0, duration: 0.28)
    /// Motion 式弹簧布局：列表增删/置顶/拖拽让位，卡片平滑滑到新位置。
    static let spring = Animation.spring(response: 0.45, dampingFraction: 0.82)
    /// Animate UI 式回弹：开关、复制成功、按钮按压，带一点过冲。
    static let bouncy = Animation.spring(response: 0.34, dampingFraction: 0.58)
    /// 卡片按压回弹。
    static let press = Animation.spring(response: 0.3, dampingFraction: 0.68)
}

/// Liquid Glass 思想的原生等价：超薄材质 + 折射感渐变 + 高光描边。
/// （macos-15 的 SDK 没有 iOS 26 的 glassEffect，这里手工做玻璃质感。）
struct GlassCapsule: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    Capsule().fill(.ultraThinMaterial)
                    // 折射感：左上亮、右下透的斜向渐变
                    Capsule().fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.38),
                                     Color.white.opacity(0.08),
                                     Color.white.opacity(0.0)],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                }
            }
            .overlay(
                Capsule().strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.65),
                                 Color.white.opacity(0.18),
                                 Color.white.opacity(0.35)],
                        startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1))
            .shadow(color: .black.opacity(0.14), radius: 14, y: 5)
    }
}

extension View {
    func glassCapsule() -> some View { modifier(GlassCapsule()) }
}

/// NumberFlow 思想：数字变化时逐位滚动，而不是直接跳变。
struct RollingNumber: View {
    let value: Int
    var body: some View {
        Text("\(value)")
            .monospacedDigit()
            .contentTransition(.numericText(value: Double(value)))
            .animation(Motion.ease, value: value)
    }
}

/// Animate UI 思想：带回弹的自定义开关，滑块过冲落位，图标保持居中。
struct BouncyToggle: View {
    @Binding var isOn: Bool
    var onSymbol = "eye.fill"
    var offSymbol = "pencil"

    var body: some View {
        Button {
            withAnimation(Motion.bouncy) { isOn.toggle() }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? Paper.accent : Paper.ink.opacity(0.18))
                    .frame(width: 52, height: 30)
                Circle()
                    .fill(Color.white)
                    .frame(width: 24, height: 24)
                    .overlay(
                        Image(systemName: isOn ? onSymbol : offSymbol)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Paper.accent)
                            .contentTransition(.symbolEffect(.replace)))
                    .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
                    .padding(3)
            }
            .frame(width: 52, height: 30)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOn ? "预览中，点按编辑" : "编辑中，点按预览")
    }
}

/// React Bits 思想：标题逐字淡入上浮，低调不喧宾夺主。
struct StaggeredText: View {
    let text: String
    var size: CGFloat = 15
    var weight: Font.Weight = .regular
    var color: Color = Paper.ink.opacity(0.5)
    @State private var appeared = false

    var body: some View {
        HStack(spacing: 1) {
            ForEach(Array(text.enumerated()), id: \.offset) { index, ch in
                Text(String(ch))
                    .font(.system(size: size, weight: weight, design: .serif))
                    .foregroundStyle(color)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 9)
                    .animation(Motion.ease.delay(Double(index) * 0.035), value: appeared)
            }
        }
        .onAppear { appeared = true }
    }
}

/// 按钮按压回弹（Animate UI 微交互）。
struct PressBounceStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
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
