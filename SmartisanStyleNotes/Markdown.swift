import SwiftUI

/// 轻量 Markdown 块渲染：标题 / 引用 / 列表 / 待办 / 段落，行内粗体走 AttributedString。
struct MarkdownView: View {
    let text: String
    var ink: Color = Paper.ink
    var baseSize: CGFloat = 17

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                block(line)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func block(_ raw: String) -> some View {
        let line = raw.trimmingCharacters(in: .whitespaces)
        if line.isEmpty {
            Spacer().frame(height: 2)
        } else if line.hasPrefix("### ") {
            inline(String(line.dropFirst(4)), size: baseSize + 2, weight: .semibold)
        } else if line.hasPrefix("## ") {
            inline(String(line.dropFirst(3)), size: baseSize + 5, weight: .bold)
        } else if line.hasPrefix("# ") {
            inline(String(line.dropFirst(2)), size: baseSize + 9, weight: .bold)
        } else if line.hasPrefix("> ") {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2).fill(Paper.accent).frame(width: 3)
                inline(String(line.dropFirst(2)), size: baseSize, weight: .regular)
                    .italic()
                    .opacity(0.85)
            }
        } else if line.hasPrefix("- [x] ") || line.hasPrefix("- [X] ") {
            todo(String(line.dropFirst(6)), done: true)
        } else if line.hasPrefix("- [ ] ") {
            todo(String(line.dropFirst(6)), done: false)
        } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
            HStack(alignment: .top, spacing: 8) {
                Text("•").foregroundStyle(Paper.accent)
                inline(String(line.dropFirst(2)), size: baseSize, weight: .regular)
            }
        } else {
            inline(line, size: baseSize, weight: .regular)
        }
    }

    private func todo(_ text: String, done: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: done ? "checkmark.square.fill" : "square")
                .foregroundStyle(done ? Paper.accent : ink.opacity(0.5))
                .font(.system(size: baseSize))
            inline(text, size: baseSize, weight: .regular)
                .strikethrough(done)
                .opacity(done ? 0.55 : 1)
        }
    }

    private func inline(_ text: String, size: CGFloat, weight: Font.Weight) -> some View {
        let attr = (try? AttributedString(
            markdown: text,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(text)
        return Text(attr)
            .font(.system(size: size, weight: weight, design: .serif))
            .foregroundStyle(ink)
            .lineSpacing(size * 0.45)
            .fixedSize(horizontal: false, vertical: true)
    }
}
