import SwiftUI

struct SearchReplaceBarView: View {
    @Binding var searchText: String
    @Binding var replaceText: String
    @Binding var isPresented: Bool
    var onFindNext: () -> Void
    var onReplace: () -> Void
    var onReplaceAll: () -> Void
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            
            TextField("Find...", text: $searchText, onCommit: onFindNext)
                .textFieldStyle(.plain)
                .frame(width: 150)
            
            Divider()
                .frame(height: 16)
            
            TextField("Replace with...", text: $replaceText, onCommit: onReplace)
                .textFieldStyle(.plain)
                .frame(width: 150)
            
            Button("Find", action: onFindNext)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .keyboardShortcut(.defaultAction)
            
            Button("Replace", action: onReplace)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(searchText.isEmpty)
            
            Button("All", action: onReplaceAll)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(searchText.isEmpty)
            
            Button(action: { isPresented = false }) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.15), radius: 6, x: 0, y: 3)
    }
}
