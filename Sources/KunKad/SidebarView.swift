import SwiftUI
import AppKit

struct SidebarView: View {
    @Binding var selectedFolderURL: URL?
    @Binding var selectedFileURL: URL?
    @Binding var files: [URL]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header / Workspace indicator
            HStack {
                Text(selectedFolderURL?.lastPathComponent.uppercased() ?? "KUNKAD")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                Spacer()
                
                Button(action: selectFolder) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 13))
                }
                .buttonStyle(.plain)
                .help("Open Workspace Folder")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            
            Divider()
                .opacity(0.1)
            
            if selectedFolderURL == nil {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "folder")
                        .font(.system(size: 24))
                        .foregroundColor(.secondary.opacity(0.5))
                    Text("No Folder Open")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                    Button("Open Folder", action: selectFolder)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
                .frame(maxWidth: .infinity)
                Spacer()
            } else {
                // File Explorer List
                List(files, id: \.self) { fileURL in
                    HStack {
                        Image(systemName: "doc.text")
                            .font(.system(size: 12))
                            .foregroundColor(selectedFileURL == fileURL ? .accentColor : .secondary)
                        
                        Text(fileURL.deletingPathExtension().lastPathComponent)
                            .font(.system(size: 13))
                            .lineLimit(1)
                            .foregroundColor(selectedFileURL == fileURL ? .primary : .secondary)
                        
                        Spacer()
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(selectedFileURL == fileURL ? Color.accentColor.opacity(0.15) : Color.clear)
                    )
                    .onTapGesture {
                        selectedFileURL = fileURL
                    }
                    .contextMenu {
                        Button("Delete Note", role: .destructive) {
                            deleteFile(fileURL)
                        }
                    }
                }
                .listStyle(.sidebar)
                
                Spacer()
                
                // Sidebar Footer with note creation
                Divider()
                    .opacity(0.1)
                
                HStack {
                    Button(action: createNewFile) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                            Text("New Note")
                        }
                        .font(.system(size: 12, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)
                    
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .frame(minWidth: 200, idealWidth: 240, maxWidth: 300)
    }
    
    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        
        if panel.runModal() == .OK {
            selectedFolderURL = panel.url
            loadFiles()
        }
    }
    
    func loadFiles() {
        guard let folderURL = selectedFolderURL else { return }
        
        do {
            let resourceKeys: [URLResourceKey] = [.isRegularFileKey, .contentModificationDateKey]
            let enumerator = FileManager.default.enumerator(
                at: folderURL,
                includingPropertiesForKeys: resourceKeys,
                options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
            )
            
            var tempFiles: [URL] = []
            while let fileURL = enumerator?.nextObject() as? URL {
                let resourceValues = try fileURL.resourceValues(forKeys: Set(resourceKeys))
                guard resourceValues.isRegularFile == true else { continue }
                
                let ext = fileURL.pathExtension.lowercased()
                if ext == "md" || ext == "txt" || ext == "markdown" {
                    tempFiles.append(fileURL)
                }
            }
            
            // Sort: most recently modified first
            files = tempFiles.sorted {
                let date1 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date.distantPast
                let date2 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date.distantPast
                return date1 > date2
            }
            
            // Auto-select first file if no active selection
            if selectedFileURL == nil || !files.contains(selectedFileURL!) {
                selectedFileURL = files.first
            }
        } catch {
            print("Error loading files in sidebar: \(error.localizedDescription)")
        }
    }
    
    private func createNewFile() {
        guard let folderURL = selectedFolderURL else { return }
        
        var index = 1
        var newFileURL: URL
        repeat {
            newFileURL = folderURL.appendingPathComponent("Untitled \(index).md")
            index += 1
        } while FileManager.default.fileExists(atPath: newFileURL.path)
        
        let initialContent = "# Untitled\n\nStart writing something beautiful..."
        do {
            try initialContent.write(to: newFileURL, atomically: true, encoding: .utf8)
            loadFiles()
            selectedFileURL = newFileURL
        } catch {
            print("Error creating note: \(error.localizedDescription)")
        }
    }
    
    private func deleteFile(_ fileURL: URL) {
        do {
            try FileManager.default.removeItem(at: fileURL)
            loadFiles()
            if selectedFileURL == fileURL {
                selectedFileURL = files.first
            }
        } catch {
            print("Error deleting note: \(error.localizedDescription)")
        }
    }
}
