import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: NoteStore
    @State private var query = ""
    @State private var path: [UUID] = []

    private var filtered: [Note] {
        let all = store.sorted
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return all }
        return all.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || $0.body.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack(alignment: .bottomTrailing) {
                Paper.background.ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(filtered) { note in
                            Button {
                                path.append(note.id)
                            } label: {
                                NoteCard(note: note)
                            }
                            .buttonStyle(CardButtonStyle())
                            .contextMenu {
                                Button {
                                    store.togglePin(note)
                                } label: {
                                    Label(note.pinned ? "取消置顶" : "置顶",
                                          systemImage: note.pinned ? "pin.slash" : "pin")
                                }
                                Button(role: .destructive) {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                        store.delete(note)
                                    }
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                        }

                        if filtered.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "note.text")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Paper.ink.opacity(0.3))
                                Text(query.isEmpty ? "还没有便签，点右下角写一张" : "没有找到相关便签")
                                    .font(.system(size: 15, design: .serif))
                                    .foregroundStyle(Paper.ink.opacity(0.5))
                            }
                            .padding(.top, 80)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 110)
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filtered.map(\.id))
                }

                Button {
                    let note = store.create()
                    path.append(note.id)
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Paper.accent)
                        .frame(width: 62, height: 62)
                }
                .glassCapsule()
                .padding(.trailing, 22)
                .padding(.bottom, 24)
            }
            .navigationTitle("便签")
            .searchable(text: $query, prompt: "搜索便签")
            .navigationDestination(for: UUID.self) { id in
                EditorView(noteID: id)
            }
            .onChange(of: store.selectedID) { id in
                // URL Scheme 新建时跳进编辑器
                if let id, path.last != id { path.append(id) }
            }
        }
        .tint(Paper.accent)
    }
}

struct NoteCard: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 6) {
                Text(note.displayTitle)
                    .font(.system(size: 19, weight: .semibold, design: .serif))
                    .foregroundStyle(Paper.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer()
                if note.pinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Paper.accent)
                }
            }
            Text(note.preview)
                .font(.system(size: 15, design: .serif))
                .foregroundStyle(Paper.ink.opacity(0.62))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            HStack {
                Text(note.updatedAt.noteStamp)
                Spacer()
                Text("\(note.wordCount) 字")
            }
            .font(.system(size: 12))
            .foregroundStyle(Paper.ink.opacity(0.42))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Paper.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Paper.line))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
