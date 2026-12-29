import Foundation
import SwiftUI

struct Note: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String = ""
    var body: String = ""
    var pinned: Bool = false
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
            return $0.updatedAt > $1.updatedAt
        }
    }

    func load() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: documentsURL),
           let decoded = try? decoder.decode([Note].self, from: data) {
            notes = decoded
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
        let note = Note()
        notes.insert(note, at: 0)
        save()
        selectedID = note.id
        return note
    }

    func update(_ note: Note) {
        guard let i = notes.firstIndex(where: { $0.id == note.id }) else { return }
        var n = note
        n.updatedAt = Date()
        notes[i] = n
        save()
    }

    func delete(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        save()
    }

    func togglePin(_ note: Note) {
        guard let i = notes.firstIndex(where: { $0.id == note.id }) else { return }
        notes[i].pinned.toggle()
        save()
    }

    func note(id: UUID) -> Note? { notes.first { $0.id == id } }
}
