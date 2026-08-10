import SwiftUI

struct WorkspaceSearchView: View {
    let files: [URL]
    @Binding var isPresented: Bool
    var onSelectNote: (URL) -> Void
    
    @State private var query: String = ""
    
    struct SearchResult: Identifiable {
        let id = UUID()
        let fileURL: URL
        let fileName: String
        let lineContent: String
        let lineNumber: Int
    }
    
    private var results: [SearchResult] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        var list: [SearchResult] = []
        let lowerQuery = query.lowercased()
        
        for file in files {
            guard let content = try? String(contentsOf: file, encoding: .utf8) else { continue }
            let lines = content.components(separatedBy: .newlines)
            for (idx, line) in lines.enumerated() {
                if line.lowercased().contains(lowerQuery) {
                    list.append(SearchResult(
                        fileURL: file,
                        fileName: file.lastPathComponent,
                        lineContent: line.trimmingCharacters(in: .whitespaces),
                        lineNumber: idx + 1
                    ))
                    if list.count >= 50 { break }
                }
            }
            if list.count >= 50 { break }
        }
        return list
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "magnifyingglass.circle.fill")
                    .font(.title2)
                    .foregroundColor(.accentColor)
                Text("Workspace Full-Text Search")
                    .font(.headline)
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            TextField("Search across all notes...", text: $query)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
            
            List(results) { res in
                Button(action: {
                    onSelectNote(res.fileURL)
                    isPresented = false
                }) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(res.fileName)
                                .font(.system(size: 13, weight: .bold))
                            Spacer()
                            Text("Line \(res.lineNumber)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Text(res.lineContent)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
            .listStyle(.inset)
            
            if results.isEmpty && !query.isEmpty {
                Text("No matching notes found.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(20)
        .frame(width: 550, height: 400)
    }
}
