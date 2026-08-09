import SwiftUI

struct InspectorView: View {
    let fileURL: URL?
    let markdownText: String
    let backlinks: [BacklinkItem]
    let snapshots: [SnapshotItem]
    let onSelectBacklink: (URL) -> Void
    let onCreateSnapshot: () -> Void
    let onRestoreSnapshot: (SnapshotItem) -> Void
    
    @State private var scratchpadText: String = ""
    
    var wordCount: Int {
        markdownText.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
    }
    
    var charCount: Int {
        markdownText.count
    }
    
    var readingTimeMinutes: Int {
        max(1, Int(ceil(Double(wordCount) / 200.0)))
    }
    
    var lineCount: Int {
        markdownText.components(separatedBy: .newlines).count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title Header
            HStack {
                Text("INSPECTOR")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            
            Divider().opacity(0.1)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Document Statistics
                    VStack(alignment: .leading, spacing: 8) {
                        Text("DOCUMENT STATS")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 6) {
                            StatRow(label: "Words", value: "\(wordCount)")
                            StatRow(label: "Characters", value: "\(charCount)")
                            StatRow(label: "Lines", value: "\(lineCount)")
                            StatRow(label: "Read Time", value: "\(readingTimeMinutes) min")
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.secondary.opacity(0.08))
                        )
                    }
                    
                    // Readability Analysis
                    let readability = ReadabilityAnalyzer.analyze(markdownText)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("READABILITY ANALYSIS")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 6) {
                            StatRow(label: "Flesch Score", value: String(format: "%.1f / 100", readability.fleschScore))
                            StatRow(label: "Reading Level", value: readability.gradeLevel)
                            StatRow(label: "Avg Sentence", value: String(format: "%.1f words", readability.avgSentenceLength))
                            StatRow(label: "Complex Words", value: "\(readability.complexWordCount)")
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.secondary.opacity(0.08))
                        )
                    }
                    
                    // Incoming Links (Backlinks)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("INCOMING LINKS (\(backlinks.count))")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.secondary)
                        
                        if backlinks.isEmpty {
                            Text("No internal notes link to this document yet. Use [[Note Title]] to create links.")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary.opacity(0.7))
                                .padding(8)
                        } else {
                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(backlinks) { link in
                                    Button(action: { onSelectBacklink(link.fileURL) }) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("📄 " + link.noteTitle)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(.accentColor)
                                            Text(link.previewSnippet)
                                                .font(.system(size: 10))
                                                .foregroundColor(.secondary)
                                                .lineLimit(2)
                                        }
                                        .padding(8)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(Color.secondary.opacity(0.06))
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    
                    // Document Snapshots
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("REVISION SNAPSHOTS (\(snapshots.count))")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.secondary)
                            Spacer()
                            Button("Take Snapshot") { onCreateSnapshot() }
                                .font(.system(size: 10, weight: .semibold))
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                        }
                        
                        if snapshots.isEmpty {
                            Text("No snapshots saved for this note yet.")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary.opacity(0.7))
                                .padding(4)
                        } else {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(snapshots) { snap in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(snap.name)
                                                .font(.system(size: 11, weight: .medium))
                                        }
                                        Spacer()
                                        Button("Restore") { onRestoreSnapshot(snap) }
                                            .font(.system(size: 10))
                                            .buttonStyle(.plain)
                                            .foregroundColor(.accentColor)
                                    }
                                    .padding(6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.secondary.opacity(0.06))
                                    )
                                }
                            }
                        }
                    }
                    
                    // Research Scratchpad
                    VStack(alignment: .leading, spacing: 8) {
                        Text("RESEARCH SCRATCHPAD")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.secondary)
                        
                        TextEditor(text: $scratchpadText)
                            .font(.system(size: 12))
                            .frame(height: 120)
                            .padding(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                            )
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .frame(minWidth: 200, idealWidth: 240, maxWidth: 300)
    }
}

struct StatRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
        }
    }
}
