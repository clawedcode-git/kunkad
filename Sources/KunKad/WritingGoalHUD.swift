import SwiftUI

struct WritingGoalHUD: View {
    let wordCount: Int
    @Binding var targetGoal: Int
    @State private var showGoalPopover: Bool = false
    
    var progress: Double {
        guard targetGoal > 0 else { return 0 }
        return min(1.0, Double(wordCount) / Double(targetGoal))
    }
    
    var isGoalReached: Bool {
        targetGoal > 0 && wordCount >= targetGoal
    }
    
    var body: some View {
        Button(action: { showGoalPopover.toggle() }) {
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 2.5)
                    Circle()
                        .trim(from: 0, to: CGFloat(progress))
                        .stroke(isGoalReached ? Color.green : Color.accentColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    
                    if isGoalReached {
                        Image(systemName: "checkmark")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.green)
                    }
                }
                .frame(width: 14, height: 14)
                
                if targetGoal > 0 {
                    Text("\(wordCount) / \(targetGoal)w")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(isGoalReached ? .green : .primary)
                } else {
                    Text("Set Goal")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Material.thin)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.secondary.opacity(0.15), lineWidth: 0.5)
                    )
            )
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showGoalPopover) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Target Word Goal")
                    .font(.system(size: 12, weight: .bold))
                
                HStack {
                    TextField("Words", value: $targetGoal, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 80)
                    Text("words")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                
                HStack(spacing: 6) {
                    Button("500w") { targetGoal = 500 }
                    Button("1000w") { targetGoal = 1000 }
                    Button("Clear") { targetGoal = 0 }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(12)
        }
    }
}
