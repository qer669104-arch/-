import SwiftUI

struct EditorView: View {
    @EnvironmentObject var store: NoteStore
    let noteID: UUID

    @State private var title = ""
    @State private var body_ = ""
    @State private var preview = false
    @State private var shareItem: ShareItem?
    @State private var loaded = false
    @FocusState private var bodyFocused: Bool

    struct ShareItem: Identifiable {
        let id = UUID()
        let image: UIImage
    }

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
                } else {
                    TextEditor(text: $body_)
                        .font(.system(size: 17, design: .serif))
                        .foregroundStyle(Paper.ink)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 16)
                        .focused($bodyFocused)
                        .onChange(of: body_) { _ in autosave() }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        preview.toggle()
                    }
                } label: {
                    Image(systemName: preview ? "pencil" : "eye")
                }
                Button {
                    if let note = currentNote, let img = renderShareImage(note: note) {
                        shareItem = ShareItem(image: img)
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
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
    }

    private func toolButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol) }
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
