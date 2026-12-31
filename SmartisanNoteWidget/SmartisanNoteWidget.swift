import SwiftUI
import WidgetKit

struct WidgetNote: Decodable {
    var title: String
    var body: String
    var pinned: Bool
    var sortOrder: Double?
    var updatedAt: Date

    var displayTitle: String {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { return t }
        let first = body.split(separator: "\n").first.map(String.init) ?? ""
        let clean = first.replacingOccurrences(of: "#", with: "")
            .trimmingCharacters(in: .whitespaces)
        return clean.isEmpty ? "无标题便签" : clean
    }

    var preview: String {
        body.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "*", with: "")
            .trimmingCharacters(in: .whitespaces)
    }
}

struct NoteEntry: TimelineEntry {
    let date: Date
    let note: WidgetNote?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> NoteEntry {
        NoteEntry(date: Date(), note: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (NoteEntry) -> Void) {
        completion(NoteEntry(date: Date(), note: loadLatest()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NoteEntry>) -> Void) {
        let entry = NoteEntry(date: Date(), note: loadLatest())
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadLatest() -> WidgetNote? {
        // 免费签名可能让 App Group 失效：读不到就返回 nil，视图走可见 fallback，绝不空白。
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.com.hannah.smartisannote")?
            .appendingPathComponent("notes.json"),
              let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let notes = try? decoder.decode([WidgetNote].self, from: data) else { return nil }
        return notes.sorted {
            if $0.pinned != $1.pinned { return $0.pinned && !$1.pinned }
            let a = $0.sortOrder ?? 0, b = $1.sortOrder ?? 0
            if a != b { return a < b }
            return $0.updatedAt > $1.updatedAt
        }.first
    }
}

struct WidgetView: View {
    var entry: NoteEntry
    @Environment(\.widgetFamily) var family

    private let paper = Color(red: 0.98, green: 0.96, blue: 0.91)
    private let ink = Color(red: 0.20, green: 0.17, blue: 0.13)
    private let accent = Color(red: 0.72, green: 0.25, blue: 0.18)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "note.text")
                    .foregroundStyle(accent)
                Text("便签")
                    .font(.system(size: 12, weight: .semibold, design: .serif))
                    .foregroundStyle(ink.opacity(0.55))
                Spacer()
                if entry.note?.pinned == true {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(accent)
                }
            }

            if let note = entry.note {
                Text(note.displayTitle)
                    .font(.system(size: family == .systemSmall ? 16 : 18,
                                  weight: .semibold, design: .serif))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                Text(note.preview)
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(ink.opacity(0.62))
                    .lineLimit(family == .systemSmall ? 3 : 4)
            } else {
                // Fallback：App Group 读不到时也显示内容，点按新建
                Text("把日子，写得好看一点")
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                Text("点按新建一张便签")
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(ink.opacity(0.62))
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(paper, for: .widget)
        .widgetURL(URL(string: "smartisannote://new"))
    }
}

@main
struct SmartisanNoteWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SmartisanNoteWidget", provider: Provider()) { entry in
            WidgetView(entry: entry)
        }
        .configurationDisplayName("最近便签")
        .description("显示最近一张便签，点按新建。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
