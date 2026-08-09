import Foundation

struct SnapshotItem: Identifiable, Hashable {
    let id = UUID()
    let timestamp: Date
    let name: String
    let fileURL: URL
}

class SnapshotManager: ObservableObject {
    @Published var snapshots: [SnapshotItem] = []
    
    private var snapshotsDirectory: URL {
        let dir = URL(fileURLWithPath: "/Users/onyx/workspace/gemini/KunKad/.snapshots")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    
    func loadSnapshots(for activeFileURL: URL?) {
        guard let fileURL = activeFileURL else {
            snapshots = []
            return
        }
        
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let dir = snapshotsDirectory
        
        var results: [SnapshotItem] = []
        if let enumerator = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.contentModificationDateKey]) {
            while let snapshotURL = enumerator.nextObject() as? URL {
                if snapshotURL.lastPathComponent.hasPrefix(baseName + "_snapshot_") {
                    let date = (try? snapshotURL.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date()
                    let formatter = DateFormatter()
                    formatter.dateStyle = .short
                    formatter.timeStyle = .medium
                    let name = formatter.string(from: date)
                    results.append(SnapshotItem(timestamp: date, name: name, fileURL: snapshotURL))
                }
            }
        }
        
        snapshots = results.sorted(by: { $0.timestamp > $1.timestamp })
    }
    
    func createSnapshot(for fileURL: URL?, content: String) {
        guard let fileURL = fileURL else { return }
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let timestampInt = Int(Date().timeIntervalSince1970)
        let snapshotFileName = "\(baseName)_snapshot_\(timestampInt).md"
        let snapshotURL = snapshotsDirectory.appendingPathComponent(snapshotFileName)
        
        try? content.write(to: snapshotURL, atomically: true, encoding: .utf8)
        loadSnapshots(for: fileURL)
    }
    
    func restoreSnapshot(_ snapshot: SnapshotItem, to targetFileURL: URL?) -> String? {
        guard let targetFileURL = targetFileURL else { return nil }
        if let content = try? String(contentsOf: snapshot.fileURL, encoding: .utf8) {
            try? content.write(to: targetFileURL, atomically: true, encoding: .utf8)
            return content
        }
        return nil
    }
}
