import SwiftUI

struct GraphNode: Identifiable {
    let id = UUID()
    let fileURL: URL
    let title: String
    var position: CGPoint
}

struct GraphEdge: Identifiable {
    let id = UUID()
    let source: CGPoint
    let target: CGPoint
}

struct GraphView: View {
    let files: [URL]
    let currentFileURL: URL?
    let onSelectNote: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var nodes: [GraphNode] = []
    @State private var edges: [GraphEdge] = []
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "circle.hexagonpath")
                    .foregroundColor(.accentColor)
                Text("Note Relationship Graph")
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
            .padding(16)
            .background(Material.thin)
            
            Divider()
            
            GeometryReader { geometry in
                ZStack {
                    Color(NSColor.windowBackgroundColor)
                    
                    // Edges
                    Canvas { context, size in
                        for edge in edges {
                            var path = Path()
                            path.move(to: edge.source)
                            path.addLine(to: edge.target)
                            context.stroke(path, with: .color(Color.accentColor.opacity(0.4)), lineWidth: 1.5)
                        }
                    }
                    
                    // Nodes
                    ForEach(nodes) { node in
                        Button(action: {
                            onSelectNote(node.fileURL)
                            dismiss()
                        }) {
                            VStack(spacing: 4) {
                                Circle()
                                    .fill(node.fileURL == currentFileURL ? Color.accentColor : Color.secondary.opacity(0.8))
                                    .frame(width: node.fileURL == currentFileURL ? 16 : 12, height: node.fileURL == currentFileURL ? 16 : 12)
                                    .shadow(color: Color.black.opacity(0.2), radius: 3)
                                
                                Text(node.title)
                                    .font(.system(size: 10, weight: node.fileURL == currentFileURL ? .bold : .regular))
                                    .foregroundColor(node.fileURL == currentFileURL ? .primary : .secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Material.ultraThin)
                                    .cornerRadius(4)
                            }
                        }
                        .buttonStyle(.plain)
                        .position(node.position)
                    }
                }
                .onAppear {
                    generateGraph(in: geometry.size)
                }
            }
        }
        .frame(width: 650, height: 450)
    }
    
    private func generateGraph(in size: CGSize) {
        guard !files.isEmpty else { return }
        
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) * 0.35
        
        var tempNodes: [GraphNode] = []
        var nodeMap: [String: CGPoint] = [:]
        
        for (index, file) in files.enumerated() {
            let angle = (Double(index) / Double(files.count)) * 2 * .pi
            let x = center.x + CGFloat(cos(angle)) * radius
            let y = center.y + CGFloat(sin(angle)) * radius
            let pos = CGPoint(x: x, y: y)
            
            let title = file.deletingPathExtension().lastPathComponent
            tempNodes.append(GraphNode(fileURL: file, title: title, position: pos))
            nodeMap[title.lowercased()] = pos
        }
        
        var tempEdges: [GraphEdge] = []
        for node in tempNodes {
            if let content = try? String(contentsOf: node.fileURL, encoding: .utf8) {
                let matches = matchesForRegex(in: content, pattern: "\\[\\[(.*?)\\]\\]")
                for match in matches {
                    let targetKey = match.lowercased().trimmingCharacters(in: .whitespaces)
                    if let targetPos = nodeMap[targetKey] {
                        tempEdges.append(GraphEdge(source: node.position, target: targetPos))
                    }
                }
            }
        }
        
        self.nodes = tempNodes
        self.edges = tempEdges
    }
    
    private func matchesForRegex(in text: String, pattern: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let results = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
        return results.compactMap { result in
            guard let range = Range(result.range(at: 1), in: text) else { return nil }
            return String(text[range])
        }
    }
}
