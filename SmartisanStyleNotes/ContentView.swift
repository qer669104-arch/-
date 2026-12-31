import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var store: NoteStore
    @State private var query = ""
    @State private var path: [UUID] = []
    @State private var dragging: Note?

    private var searching: Bool {
        !query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var filtered: [Note] {
        let all = store.sorted
        guard searching else { return all }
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
                        if !searching {
                            // React Bits 逐字入场 + NumberFlow 便签数滚动
                            HStack(alignment: .firstTextBaseline) {
                                StaggeredText(text: "把日子，写得好看一点", size: 15)
                                Spacer()
                                HStack(spacing: 2) {
                                    RollingNumber(value: store.notes.count)
                                    Text("张")
                                }
                                .font(.system(size: 13, design: .serif))
                                .foregroundStyle(Paper.ink.opacity(0.45))
                            }
                            .padding(.horizontal, 4)
                        }

                        ForEach(filtered) { note in
                            ZStack(alignment: .topTrailing) {
                                Button {
                                    path.append(note.id)
                                } label: {
                                    NoteCard(note: note)
                                }
                                .buttonStyle(CardButtonStyle())

                                // 置顶/删除放进可见菜单，把长按让给拖拽排序
                                Menu {
                                    Button {
                                        withAnimation(Motion.spring) {
                                            store.togglePin(note)
                                        }
                                    } label: {
                                        Label(note.pinned ? "取消置顶" : "置顶",
                                              systemImage: note.pinned ? "pin.slash" : "pin")
                                    }
                                    Button(role: .destructive) {
                                        withAnimation(Motion.spring) {
                                            store.delete(note)
                                        }
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Paper.ink.opacity(0.4))
                                        .frame(width: 36, height: 36)
                                        .contentShape(Rectangle())
                                }
                                .padding(.top, 8)
                                .padding(.trailing, 8)
                            }
                            // Motion 弹簧布局：增删/置顶/让位时卡片滑到新位置
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.92).combined(with: .opacity),
                                removal: .scale(scale: 0.94).combined(with: .opacity)))
                            .opacity(dragging?.id == note.id ? 0.55 : 1)
                            .scaleEffect(dragging?.id == note.id ? 1.02 : 1)
                            .animation(Motion.bouncy, value: dragging?.id)
                            // dnd kit 式拖拽：长按拖起，相邻项提前让位（搜索时禁用）
                            .noteDrag(note: note, dragging: $dragging,
                                      store: store, enabled: !searching)
                        }

                        if filtered.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "note.text")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Paper.ink.opacity(0.3))
                                StaggeredText(
                                    text: searching ? "没有找到相关便签" : "还没有便签，点右下角写一张",
                                    size: 15)
                            }
                            .padding(.top, 80)
                            .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 110)
                    .animation(Motion.spring, value: filtered.map(\.id))
                }

                // Liquid Glass 悬浮新建按钮
                Button {
                    let note = store.create()
                    path.append(note.id)
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Paper.accent)
                        .frame(width: 62, height: 62)
                }
                .buttonStyle(PressBounceStyle())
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

/// dnd kit 式拖拽的挂载点：长按拖起卡片，拖到目标卡片上时它提前让位。
struct NoteDragModifier: ViewModifier {
    let note: Note
    @Binding var dragging: Note?
    let store: NoteStore
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content
                .onDrag {
                    dragging = note
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    return NSItemProvider(object: note.id.uuidString as NSString)
                }
                .onDrop(of: [.text],
                        delegate: NoteDropDelegate(target: note,
                                                   dragging: $dragging,
                                                   store: store))
        } else {
            content
        }
    }
}

extension View {
    func noteDrag(note: Note, dragging: Binding<Note?>,
                  store: NoteStore, enabled: Bool) -> some View {
        modifier(NoteDragModifier(note: note, dragging: dragging,
                                  store: store, enabled: enabled))
    }
}

struct NoteDropDelegate: DropDelegate {
    let target: Note
    @Binding var dragging: Note?
    let store: NoteStore

    func dropEntered(info: DropInfo) {
        guard let dragging, dragging.id != target.id,
              dragging.pinned == target.pinned else { return }
        // 相邻项提前让位：进入目标区域就弹簧滑开，松手自然落位
        withAnimation(Motion.spring) {
            store.move(draggedID: dragging.id, before: target.id)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        withAnimation(Motion.bouncy) { dragging = nil }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        return true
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
                    .padding(.trailing, 30)
                Spacer()
                if note.pinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Paper.accent)
                        .padding(.trailing, 26)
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
                // NumberFlow：字数逐位滚动
                HStack(spacing: 2) {
                    RollingNumber(value: note.wordCount)
                    Text("字")
                }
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
            .animation(Motion.press, value: configuration.isPressed)
    }
}
