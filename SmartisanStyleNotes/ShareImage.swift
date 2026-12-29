import SwiftUI

/// 锤子便签式长图：暖白纸感 + 衬线排版 + 底部落款。
struct NoteShareCard: View {
    let note: Note

    private let paperInk = Color(red: 0.20, green: 0.17, blue: 0.13)

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            if !note.title.trimmingCharacters(in: .whitespaces).isEmpty {
                Text(note.title)
                    .font(.system(size: 30, weight: .bold, design: .serif))
                    .foregroundStyle(paperInk)
            }
            MarkdownView(text: note.body, ink: paperInk, baseSize: 19)

            Spacer().frame(height: 18)
            Rectangle().fill(paperInk.opacity(0.15)).frame(height: 1)
            HStack {
                Text("锤子便签")
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                Spacer()
                Text(note.updatedAt.noteStamp)
                    .font(.system(size: 13))
                    .opacity(0.6)
            }
            .foregroundStyle(paperInk)
        }
        .padding(44)
        .frame(width: 750)
        .background(Color(red: 0.98, green: 0.96, blue: 0.91))
    }
}

@MainActor
func renderShareImage(note: Note) -> UIImage? {
    let renderer = ImageRenderer(content: NoteShareCard(note: note))
    renderer.scale = 2
    return renderer.uiImage
}
