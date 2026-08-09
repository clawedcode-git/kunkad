import SwiftUI

struct HeadingItem: Identifiable, Hashable {
    let id = UUID()
    let level: Int
    let text: String
    let lineNumber: Int
}

struct OutlineView: View {
    let text: String
    let onSelectHeading: (HeadingItem) -> Void
    
    var headings: [HeadingItem] {
        var result: [HeadingItem] = []
        let lines = text.components(separatedBy: .newlines)
        
        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("#") {
                var level = 0
                for char in trimmed {
                    if char == "#" { level += 1 }
                    else { break }
                }
                if level >= 1 && level <= 6 {
                    let titleIndex = trimmed.index(trimmed.startIndex, offsetBy: level)
                    let title = String(trimmed[titleIndex...]).trimmingCharacters(in: .whitespaces)
                    if !title.isEmpty {
                        result.append(HeadingItem(level: level, text: title, lineNumber: index))
                    }
                }
            }
        }
        return result
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("OUTLINE")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            
            Divider().opacity(0.1)
            
            if headings.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "list.bullet.indent")
                        .font(.system(size: 24))
                        .foregroundColor(.secondary.opacity(0.5))
                    Text("No Headings Found")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                    Text("Use #, ##, ### to create sections")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary.opacity(0.7))
                }
                .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(headings) { item in
                            Button(action: { onSelectHeading(item) }) {
                                HStack(spacing: 6) {
                                    Text(String(repeating: "  ", count: max(0, item.level - 1)) + "• " + item.text)
                                        .font(.system(size: item.level == 1 ? 13 : 12, weight: item.level == 1 ? .semibold : .regular))
                                        .foregroundColor(item.level == 1 ? .primary : .secondary)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.vertical, 3)
                                .padding(.horizontal, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
        .frame(minWidth: 180, idealWidth: 220, maxWidth: 280)
    }
}
