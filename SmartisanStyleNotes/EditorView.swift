import SwiftUI

struct EditorView: View {
    @EnvironmentObject var store: NoteStore
    let noteID: UUID

    @State private var title = ""
    @State private var body_ = ""
    @State private var preview = false
    @State private var shareItem: ShareItem?
    @State private var loaded = false
    // Magic UI 微交互状态：保存指示 + 复制成功态
    @State private var saved = true
    @State private var copied = false
    @State private var saveWork: DispatchWorkItem?
    @FocusState private var bodyFocused: Bool

    struct ShareItem: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    private var wordCount: Int { title.count + body_.count }

    var body: some View {
        ZStack {
            Paper.background.ignoresSafeArea()
            VStack(spacing: 0) {
                TextField("标题", text: $title)
                    .font(.system(size: 26, weight: .bold, design: .serif))
                    .foregroundStyle(Paper.ink)
                    .padding(.horizontal, 22)
                    .padding(.top, 14)
                    .onChange(of: title) { _ in autosave() }

                if preview {
                    ScrollView {
                        MarkdownView(text: body_)
                            .padding(22)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    TextEditor(text: $body_)
                        .font(.system(size: 17, design: .serif))
                        .foregroundStyle(Paper.ink)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 16)
                        .focused($bodyFocused)
                        .onChange(of: body_) { _ in autosave() }
                        .transition(.opacity)
                }
            }
            .animation(Motion.spring, value: preview)
        }
        .navigationBarTitleDisplayMode(.inline)
        // Liquid Glass 底部状态栏：预览回弹开关 + 字数滚动 + 保存/复制微交互
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 14) {
                Text("预览")
                    .font(.system(size: 13, weight: .medium, design: .serif))
                    .foregroundStyle(Paper.ink.opacity(0.65))
                BouncyToggle(isOn: $preview)

                Spacer()

                HStack(spacing: 2) {
                    RollingNumber(value: wordCount)
                    Text("字")
                }
                .font(.system(size: 13, design: .serif))
                .foregroundStyle(Paper.ink.opacity(0.5))

                // 保存状态微交互：编辑中转圈感圆点 -> 已保存对勾弹入
                HStack(spacing: 4) {
                    Image(systemName: saved ? "checkmark.circle.fill" : "circle.dotted")
                        .font(.system(size: 14))
                        .foregroundStyle(saved ? Color.green : Paper.ink.opacity(0.4))
                        .contentTransition(.symbolEffect(.replace))
                        .scaleEffect(saved ? 1 : 0.85)
                    Text(saved ? "已保存" : "编辑中")
                        .font(.system(size: 12))
                        .foregroundStyle(Paper.ink.opacity(0.5))
                }
                .animation(Motion.bouncy, value: saved)

                // Magic UI 复制按钮：成功态图标 morph + 回弹
                Button {
                    copyNote()
                } label: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(copied ? Color.green : Paper.accent)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 34, height: 34)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressBounceStyle())
                .accessibilityLabel("复制全文")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .glassCapsule()
            .padding(.horizontal, 18)
            .padding(.bottom, 8)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if let note = currentNote, let img = renderShareImage(note: note) {
                        shareItem = ShareItem(image: img)
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .buttonStyle(PressBounceStyle())
            }
            ToolbarItemGroup(placement: .keyboard) {
                toolButton("textformat.size.larger") { insertLinePrefix("# ") }
                toolButton("bold") { appendInline("**粗体**") }
                toolButton("list.bullet") { insertLinePrefix("- ") }
                toolButton("text.quote") { insertLinePrefix("> ") }
                toolButton("checklist") { insertLinePrefix("- [ ] ") }
                Spacer()
                Button("完成") { bodyFocused = false }
            }
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(image: item.image)
        }
        .onAppear {
            guard !loaded, let note = store.note(id: noteID) else { return }
            title = note.title
            body_ = note.body
            loaded = true
        }
        .onDisappear { autosave() }
    }

    private var currentNote: Note? {
        guard var note = store.note(id: noteID) else { return nil }
        note.title = title
        note.body = body_
        return note
    }

    private func autosave() {
        guard loaded, let note = currentNote else { return }
        store.update(note)
        // 打字时显示「编辑中」，停手 0.7 秒后对勾弹入「已保存」
        if saved { withAnimation(Motion.gentle) { saved = false } }
        saveWork?.cancel()
        let work = DispatchWorkItem {
            withAnimation(Motion.bouncy) { saved = true }
        }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: work)
    }

    private func copyNote() {
        let text = [title, body_]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
        UIPasteboard.general.string = text
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(Motion.bouncy) { copied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(Motion.gentle) { copied = false }
        }
    }

    private func toolButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol) }
            .buttonStyle(PressBounceStyle())
    }

    private func insertLinePrefix(_ prefix: String) {
        if body_.isEmpty || body_.hasSuffix("\n") {
            body_ += prefix
        } else {
            body_ += "\n" + prefix
        }
    }

    private func appendInline(_ text: String) {
        body_ += text
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let image: UIImage
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [image], applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
