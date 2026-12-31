import Foundation
import SwiftUI

struct Note: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String = ""
    var body: String = ""
    var pinned: Bool = false
    /// 拖拽排序位置（同组内升序）。旧数据没有这个字段，解码时默认 0 并迁移。
    var sortOrder: Double = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var displayTitle: String {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { return t }
        let first = body.split(separator: "\n").first.map(String.init) ?? ""
        let clean = first.replacingOccurrences(of: "#", with: "")
            .trimmingCharacters(in: .whitespaces)
        return clean.isEmpty ? "无标题便签" : clean
    }

    var preview: String {
        let lines = body.split(separator: "\n").map(String.init)
        let rest = lines.dropFirst().joined(separator: " ")
        let text = (title.isEmpty ? rest : body.replacingOccurrences(of: "\n", with: " "))
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "*", with: "")
            .trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? "空白便签" : text
    }

    var wordCount: Int { body.count + title.count }
}

extension Note {
    enum CodingKeys: String, CodingKey {
        case id, title, body, pinned, sortOrder, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        body = try c.decodeIfPresent(String.self, forKey: .body) ?? ""
        pinned = try c.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
        // 旧版 notes.json 没有 sortOrder：默认 0，load() 里再按更新时间迁移赋值
        sortOrder = try c.decodeIfPresent(Double.self, forKey: .sortOrder) ?? 0
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(body, forKey: .body)
        try c.encode(pinned, forKey: .pinned)
        try c.encode(sortOrder, forKey: .sortOrder)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encode(updatedAt, forKey: .updatedAt)
    }
}

@MainActor
final class NoteStore: ObservableObject {
    @Published var notes: [Note] = []
    @Published var selectedID: UUID?

    static let appGroup = "group.com.hannah.smartisannote"

    private var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("notes.json")
    }
    private var groupURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroup)?
            .appendingPathComponent("notes.json")
    }

    init() { load() }

    var sorted: [Note] {
        notes.sorted {
            if $0.pinned != $1.pinned { return $0.pinned && !$1.pinned }
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.updatedAt > $1.updatedAt
        }
    }

    /// 某组（置顶/普通）当前最小的 sortOrder，新卡片插到组首用。
    private func headOrder(pinned: Bool) -> Double {
        (notes.filter { $0.pinned == pinned }.map(\.sortOrder).min() ?? 1) - 1
    }

    func load() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: documentsURL),
           let decoded = try? decoder.decode([Note].self, from: data) {
            notes = decoded
            // 旧数据迁移：sortOrder 全为 0 时按更新时间倒序赋序，保持原有排列
            if notes.count > 1 && notes.allSatisfy({ $0.sortOrder == 0 }) {
                let byTime = notes.sorted { $0.updatedAt > $1.updatedAt }
                for (i, n) in byTime.enumerated() {
                    if let j = notes.firstIndex(where: { $0.id == n.id }) {
                        notes[j].sortOrder = Double(i)
                    }
                }
                save()
            }
        } else {
            notes = [Note(title: "欢迎使用锤子便签",
                          body: "# 欢迎\n\n这是一张**暖白纸感**便签。\n\n- 点右下角按钮新建\n- 编辑器里可以用 Markdown 工具栏\n- 写完可以生成长图分享\n\n> 把日子，写得好看一点。",
                          pinned: true)]
            save()
        }
    }

    func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(notes) else { return }
        try? data.write(to: documentsURL, options: .atomic)
        if let groupURL { try? data.write(to: groupURL, options: .atomic) }
    }

    @discardableResult
    func create() -> Note {
        var note = Note()
        note.sortOrder = headOrder(pinned: false)
        notes.insert(note, at: 0)
        save()
        selectedID = note.id
        return note
    }

    func update(_ note: Note) {
        guard let i = notes.firstIndex(where: { $0.id == note.id }) else { return }
        var n = note
        n.updatedAt = Date()
        n.sortOrder = notes[i].sortOrder
        n.pinned = notes[i].pinned
        n.createdAt = notes[i].createdAt
        notes[i] = n
        save()
    }

    func delete(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        save()
    }

    func togglePin(_ note: Note) {
        guard let i = notes.firstIndex(where: { $0.id == note.id }) else { return }
        let target = !notes[i].pinned
        notes[i].sortOrder = headOrder(pinned: target)
        notes[i].pinned = target
        save()
    }

    /// dnd kit 式拖拽排序：把 dragged 移到 target 的位置（同组内），
    /// 组内 sortOrder 重新编号并持久化。跨置顶组不移动。
    func move(draggedID: UUID, before targetID: UUID) {
        var list = sorted
        guard let from = list.firstIndex(where: { $0.id == draggedID }),
              let to = list.firstIndex(where: { $0.id == targetID }),
              from != to,
              list[from].pinned == list[to].pinned else { return }
        let item = list.remove(at: from)
        list.insert(item, at: to)
        // 只重编号被拖动的那一组
        var order = 0.0
        for n in list where n.pinned == item.pinned {
            if let j = notes.firstIndex(where: { $0.id == n.id }) {
                notes[j].sortOrder = order
            }
            order += 1
        }
        save()
    }

    func note(id: UUID) -> Note? { notes.first { $0.id == id } }
}
