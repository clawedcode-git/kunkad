import SwiftUI

struct TypingTutorView: View {
    @Binding var isPresented: Bool
    
    private let samplePassages = [
        "The quick brown fox jumps over the lazy dog.",
        "Programming is the art of telling another human what one wants the computer to do.",
        "Perfection is achieved not when there is nothing more to add, but when there is nothing left to take away.",
        "Simplicity is prerequisite for reliability."
    ]
    
    @State private var passageIndex = 0
    @State private var typedText = ""
    @State private var startTime: Date? = nil
    @State private var wpm: Int = 0
    @State private var accuracy: Double = 100.0
    @State private var isFinished = false
    
    private var targetPassage: String {
        samplePassages[passageIndex]
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Image(systemName: "keyboard.badge.ellipsis")
                    .font(.title2)
                    .foregroundColor(.accentColor)
                Text("KunKad Typing Tutor")
                    .font(.headline)
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            // Metrics HUD
            HStack(spacing: 30) {
                VStack {
                    Text("\(wpm)")
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundColor(.accentColor)
                    Text("WPM")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                VStack {
                    Text(String(format: "%.1f%%", accuracy))
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundColor(accuracy >= 95 ? .green : (accuracy >= 80 ? .orange : .red))
                    Text("ACCURACY")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(10)
            
            // Target Passage Display with Character Highlighting
            ScrollView {
                HStack(spacing: 0) {
                    ForEach(Array(targetPassage.enumerated()), id: \.offset) { idx, char in
                        Text(String(char))
                            .font(.system(size: 18, weight: .medium, design: .monospaced))
                            .foregroundColor(characterColor(at: idx))
                            .background(idx == typedText.count ? Color.accentColor.opacity(0.3) : Color.clear)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 100)
            .background(Color.secondary.opacity(0.05))
            .cornerRadius(8)
            
            // Input Text Area
            TextEditor(text: $typedText)
                .font(.system(size: 16, design: .monospaced))
                .frame(height: 80)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
                .disabled(isFinished)
                .onChange(of: typedText) { _, newText in
                    handleTypingChange(newText)
                }
            
            // Actions
            HStack {
                Button("Next Passage") {
                    nextPassage()
                }
                .buttonStyle(.bordered)
                
                Button("Restart") {
                    resetSession()
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                if isFinished {
                    Text("🎉 Lesson Complete!")
                        .font(.headline)
                        .foregroundColor(.green)
                }
            }
        }
        .padding(24)
        .frame(width: 580, height: 440)
        .onAppear {
            resetSession()
        }
    }
    
    private func characterColor(at idx: Int) -> Color {
        if idx < typedText.count {
            let targetChar = targetPassage[targetPassage.index(targetPassage.startIndex, offsetBy: idx)]
            let typedChar = typedText[typedText.index(typedText.startIndex, offsetBy: idx)]
            return targetChar == typedChar ? .green : .red
        }
        return .primary.opacity(0.6)
    }
    
    private func handleTypingChange(_ text: String) {
        if startTime == nil && !text.isEmpty {
            startTime = Date()
        }
        
        // Calculate Metrics
        if let start = startTime {
            let elapsedMinutes = max(Date().timeIntervalSince(start) / 60.0, 0.01)
            let wordCount = Double(text.count) / 5.0
            wpm = Int(wordCount / elapsedMinutes)
        }
        
        var correctMatches = 0
        let minLen = min(text.count, targetPassage.count)
        for i in 0..<minLen {
            let tIdx = targetPassage.index(targetPassage.startIndex, offsetBy: i)
            let typedIdx = text.index(text.startIndex, offsetBy: i)
            if targetPassage[tIdx] == text[typedIdx] {
                correctMatches += 1
            }
        }
        
        accuracy = text.isEmpty ? 100.0 : (Double(correctMatches) / Double(text.count)) * 100.0
        
        if text.count >= targetPassage.count {
            isFinished = true
        }
    }
    
    private func resetSession() {
        typedText = ""
        startTime = nil
        wpm = 0
        accuracy = 100.0
        isFinished = false
    }
    
    private func nextPassage() {
        passageIndex = (passageIndex + 1) % samplePassages.count
        resetSession()
    }
}
