import SwiftUI
import AppKit

@main
struct KunKadApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .background(WindowAccessor { window in
                    guard let window = window else { return }
                    window.titleVisibility = .hidden
                    window.titlebarAppearsTransparent = true
                    window.styleMask.insert(.fullSizeContentView)
                    window.center()
                    window.minSize = NSSize(width: 800, height: 500)
                })
                .onOpenURL { url in
                    handleIncomingURL(url)
                }
        }
        .windowStyle(.hiddenTitleBar)
    }
    
    private func handleIncomingURL(_ url: URL) {
        if url.scheme == "kunkad" && url.host == "quicknote" {
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            if let text = components?.queryItems?.first(where: { $0.name == "text" })?.value {
                let filename = "QuickNote_\(Int(Date().timeIntervalSince1970)).md"
                let folderPath = "/Users/onyx/workspace/gemini/KunKad"
                let fileURL = URL(fileURLWithPath: folderPath).appendingPathComponent(filename)
                try? text.write(to: fileURL, atomically: true, encoding: .utf8)
            }
        }
    }
}

struct WindowAccessor: NSViewRepresentable {
    var callback: (NSWindow?) -> Void
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            self.callback(view.window)
        }
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {}
}
