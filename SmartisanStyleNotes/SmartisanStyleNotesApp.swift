import SwiftUI

@main
struct SmartisanStyleNotesApp: App {
    @StateObject private var store = NoteStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onOpenURL { url in
                    // smartisannote://new 新建便签并打开编辑器
                    guard url.scheme == "smartisannote" else { return }
                    if url.host == "new" || url.path.contains("new") {
                        store.create()
                    }
                }
        }
    }
}
