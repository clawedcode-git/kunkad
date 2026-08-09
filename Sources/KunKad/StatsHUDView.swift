import SwiftUI

struct StatsHUDView: View {
    let text: String
    @State private var isHovered = false
    @State private var isTyping = false
    @State private var typingTimer: Timer? = nil
    
    var wordCount: Int {
        let components = text.components(separatedBy: .whitespacesAndNewlines)
        return components.filter { !$0.isEmpty }.count
    }
    
    var charCount: Int {
        return text.count
    }
    
    var readingTime: Int {
        let wpm = 200
        let minutes = Double(wordCount) / Double(wpm)
        return max(1, Int(ceil(minutes)))
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Group {
                Text("\(wordCount) words")
                Text("•")
                Text("\(charCount) chars")
                Text("•")
                Text("\(readingTime) min read")
            }
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Material.thin)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.15), lineWidth: 0.5)
                )
        )
        .shadow(color: Color.black.opacity(0.08), radius: 3, x: 0, y: 1)
        .opacity(isHovered ? 0.95 : (isTyping ? 0.05 : 0.75))
        .animation(.easeInOut(duration: 0.4), value: isTyping)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onChange(of: text) { _, _ in
            // Set typing state to fade out HUD
            isTyping = true
            
            // Reset timer to fade HUD back in after typing pauses
            typingTimer?.invalidate()
            typingTimer = Timer.scheduledTimer(withTimeInterval: 1.8, repeats: false) { _ in
                withAnimation {
                    isTyping = false
                }
            }
        }
        .onDisappear {
            typingTimer?.invalidate()
        }
    }
}
