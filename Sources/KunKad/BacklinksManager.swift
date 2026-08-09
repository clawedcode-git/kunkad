import Foundation

struct BacklinkItem: Identifiable, Hashable {
    let id = UUID()
    let fileURL: URL
    let noteTitle: String
    let previewSnippet: String
}

class BacklinksManager: ObservableObject {
    @Published var incomingBacklinks: [BacklinkItem] = []
    
    func scanBacklinks(for activeFileURL: URL?, in files: [URL]) {
        guard let activeFileURL = activeFileURL else {
            incomingBacklinks = []
            return
        }
        
        let activeNoteName = activeFileURL.deletingPathExtension().lastPathComponent.lowercased()
        var results: [BacklinkItem] = []
        
        for file in files {
            if file == activeFileURL { continue }
            
            do {
                let content = try String(contentsOf: file, encoding: .utf8)
                let lines = content.components(separatedBy: .newlines)
                
                for line in lines {
                    if line.lowercased().contains("[[\(activeNoteName)]]") || line.lowercased().contains("[[\(activeFileURL.deletingPathExtension().lastPathComponent.lowercased())]]") {
                        let noteTitle = file.deletingPathExtension().lastPathComponent
                        let snippet = line.trimmingCharacters(in: .whitespaces)
                        results.append(BacklinkItem(fileURL: file, noteTitle: noteTitle, previewSnippet: snippet))
                        break
                    }
                }
            } catch {
                continue
            }
        }
        
        incomingBacklinks = results
    }
}
