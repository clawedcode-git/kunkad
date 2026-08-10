import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var vimEngine = VimEngine()
    @StateObject private var pdfExportTrigger = PDFExportTrigger()
    @StateObject private var navHistory = NavigationHistory()
    @StateObject private var themeManager = ThemeManager()
    
    @State private var selectedFolderURL: URL? = nil
    @State private var selectedFileURL: URL? = nil
    @State private var files: [URL] = []
    @State private var markdownText: String = ""
    @State private var targetLine: Int? = nil
    @State private var targetGoal: Int = 0
    
    @StateObject private var backlinksManager = BacklinksManager()
    @StateObject private var snapshotManager = SnapshotManager()
    
    // Toggle Configurations
    @State private var showSidebar: Bool = false
    @State private var showOutline: Bool = false
    @State private var showPreview: Bool = true
    @State private var showInspector: Bool = false
    @State private var showPublishingModal: Bool = false
    @State private var showGraphModal: Bool = false
    @State private var showSplitView: Bool = false
    @State private var splitMarkdownText: String = "# Secondary Note\n\nReference notes or outline here."
    @State private var showSearchReplaceBar: Bool = false
    @State private var showWorkspaceSearch: Bool = false
    @State private var showTypingTutor: Bool = false
    @State private var findText: String = ""
    @State private var replaceText: String = ""
    
    @State private var isFocusMode: Bool = true
    @State private var isTypewriterMode: Bool = true
    @State private var isHemingwayMode: Bool = false
    @State private var soundEnabled: Bool = true
    @State private var vimEnabled: Bool = false
    
    var body: some View {
        HSplitView {
            // 1. File Sidebar (Collapsible)
            if showSidebar {
                SidebarView(
                    selectedFolderURL: $selectedFolderURL,
                    selectedFileURL: $selectedFileURL,
                    files: $files
                )
                .background(themeManager.currentTheme == .system ? Color(NSColor.windowBackgroundColor) : Color(themeManager.currentTheme.backgroundColor))
                .transition(.move(edge: .leading))
            }
            
            // 2. Document Outline / TOC Panel (Collapsible)
            if showOutline {
                OutlineView(text: markdownText) { item in
                    targetLine = item.lineNumber
                }
                .background(themeManager.currentTheme == .system ? Color(NSColor.windowBackgroundColor).opacity(0.8) : Color(themeManager.currentTheme.backgroundColor).opacity(0.8))
                .transition(.move(edge: .leading))
            }
            
            // 3. Main Editor Pane
            Group {
                if selectedFileURL != nil {
                    EditorView(
                        text: $markdownText,
                        targetLine: $targetLine,
                        vimEngine: vimEngine,
                        isFocusMode: isFocusMode,
                        soundEnabled: soundEnabled,
                        vimEnabled: vimEnabled,
                        isTypewriterMode: isTypewriterMode,
                        isHemingwayMode: isHemingwayMode,
                        fileURL: selectedFileURL,
                        theme: themeManager.currentTheme
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(themeManager.currentTheme == .system ? Color.clear : Color(themeManager.currentTheme.backgroundColor))
                    .overlay(alignment: .topTrailing) {
                        if showSearchReplaceBar {
                            SearchReplaceBarView(
                                searchText: $findText,
                                replaceText: $replaceText,
                                isPresented: $showSearchReplaceBar,
                                onFindNext: performFindNext,
                                onReplace: performReplace,
                                onReplaceAll: performReplaceAll
                            )
                            .padding(.top, 16)
                            .padding(.trailing, 24)
                        }
                    }
                    .overlay(alignment: .bottomLeading) {
                        HStack(spacing: 12) {
                            VimStatusHUD(vimEnabled: $vimEnabled, vimEngine: vimEngine, soundEnabled: $soundEnabled)
                            WritingGoalHUD(wordCount: wordCount, targetGoal: $targetGoal)
                        }
                        .padding(.leading, 24)
                        .padding(.bottom, 20)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        StatsHUDView(text: markdownText)
                            .padding(.trailing, 24)
                            .padding(.bottom, 20)
                    }
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary.opacity(0.4))
                        Text("Select or create a note in the sidebar to begin writing.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        if selectedFolderURL == nil {
                            Button("Open Workspace Folder") {
                                showSidebar = true
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(minWidth: 400, idealWidth: 600)
            
            // 3b. Secondary Split Editor Pane (Collapsible)
            if showSplitView {
                EditorView(
                    text: $splitMarkdownText,
                    targetLine: .constant(nil),
                    vimEngine: vimEngine,
                    isFocusMode: false,
                    soundEnabled: soundEnabled,
                    vimEnabled: false,
                    isTypewriterMode: false,
                    isHemingwayMode: false,
                    fileURL: nil,
                    theme: themeManager.currentTheme
                )
                .frame(minWidth: 300, idealWidth: 450)
                .transition(.move(edge: .trailing))
            }
            
            // 4. Web Preview Pane (Collapsible)
            if showPreview && selectedFileURL != nil {
                PreviewView(
                    markdown: $markdownText,
                    pdfExportTrigger: pdfExportTrigger,
                    themeName: themeManager.currentTheme.cssThemeName,
                    onSelectInternalNote: openInternalNote
                )
                .frame(minWidth: 300, idealWidth: 500)
                .background(themeManager.currentTheme == .system ? Color(NSColor.windowBackgroundColor) : Color(themeManager.currentTheme.backgroundColor))
                .transition(.move(edge: .trailing))
            }
            
            // 5. Reference Inspector Pane (Collapsible)
            if showInspector {
                InspectorView(
                    fileURL: selectedFileURL,
                    markdownText: markdownText,
                    backlinks: backlinksManager.incomingBacklinks,
                    snapshots: snapshotManager.snapshots,
                    onSelectBacklink: { fileURL in
                        selectedFileURL = fileURL
                    },
                    onCreateSnapshot: {
                        snapshotManager.createSnapshot(for: selectedFileURL, content: markdownText)
                    },
                    onRestoreSnapshot: { snapshot in
                        if let restoredContent = snapshotManager.restoreSnapshot(snapshot, to: selectedFileURL) {
                            markdownText = restoredContent
                        }
                    }
                )
                .background(themeManager.currentTheme == .system ? Color(NSColor.windowBackgroundColor).opacity(0.8) : Color(themeManager.currentTheme.backgroundColor).opacity(0.8))
                .transition(.move(edge: .trailing))
            }
        }
        .frame(minWidth: 800, minHeight: 500)
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                // Navigation History Buttons
                Button(action: {
                    if let previous = navHistory.goBack() {
                        selectedFileURL = previous
                    }
                }) {
                    Image(systemName: "chevron.left")
                }
                .disabled(!navHistory.canGoBack)
                .help("Navigate Back (Cmd + [)")
                
                Button(action: {
                    if let next = navHistory.goForward() {
                        selectedFileURL = next
                    }
                }) {
                    Image(systemName: "chevron.right")
                }
                .disabled(!navHistory.canGoForward)
                .help("Navigate Forward (Cmd + ])")
                
                Button(action: { withAnimation { showSidebar.toggle() } }) {
                    Image(systemName: "sidebar.left")
                }
                .help("Toggle Workspace Sidebar (Cmd + \\)")
                
                Button(action: { withAnimation { showOutline.toggle() } }) {
                    Image(systemName: "list.bullet.indent")
                }
                .help("Toggle Document Outline / Table of Contents (Cmd + Option + O)")
                
                Button(action: { withAnimation { showPreview.toggle() } }) {
                    Image(systemName: "sidebar.right")
                }
                .help("Toggle Live HTML Preview (Cmd + Option + P)")
                
                Button(action: { withAnimation { showInspector.toggle() } }) {
                    Image(systemName: "info.circle")
                }
                .help("Toggle Inspector & Stats Panel (Cmd + Option + I)")
                
                Button(action: { showGraphModal.toggle() }) {
                    Image(systemName: "circle.hexagonpath")
                }
                .help("Open Note Relationship Graph (Cmd + Option + G)")
            }
            
            ToolbarItemGroup(placement: .primaryAction) {
                Button(action: { withAnimation { showSearchReplaceBar.toggle() } }) {
                    Image(systemName: "magnifyingglass")
                }
                .help("In-Editor Find & Replace (Cmd + F)")
                
                Button(action: { showWorkspaceSearch.toggle() }) {
                    Image(systemName: "doc.text.magnifyingglass")
                }
                .help("Workspace Full-Text Search (Cmd + Shift + Option + F)")
                
                Button(action: { showTypingTutor.toggle() }) {
                    Image(systemName: "keyboard.badge.ellipsis")
                }
                .help("Open Typing Tutor Practice (Cmd + Shift + K)")
                
                // Theme Picker Menu
                Menu {
                    ForEach(AppTheme.allCases) { theme in
                        Button(action: { themeManager.currentTheme = theme }) {
                            HStack {
                                Text(theme.rawValue)
                                if themeManager.currentTheme == theme {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "paintpalette")
                }
                .help("Change Editor Theme (Nord, Dracula, Solarized, Sepia, System)")
                
                Button(action: { isTypewriterMode.toggle() }) {
                    Image(systemName: isTypewriterMode ? "text.aligncenter" : "text.alignleft")
                }
                .help("Toggle Typewriter Center-Scrolling Mode (Cmd + Shift + Y)")
                
                Button(action: { isFocusMode.toggle() }) {
                    Image(systemName: isFocusMode ? "eye.fill" : "eye.slash")
                }
                .help("Toggle Focus Mode Active Line Highlight (Cmd + Shift + F)")
                
                // Sound Profile Picker Menu
                Menu {
                    ForEach(SwitchProfile.allCases) { profile in
                        Button(action: { SoundPlayer.shared.setProfile(profile) }) {
                            HStack {
                                Text(profile.rawValue)
                                if SoundPlayer.shared.currentProfile == profile {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                }
                .help("Keyboard Audio Switches (Cherry MX Blue, Brown, Topre)")
                
                Button(action: { vimEnabled.toggle() }) {
                    Image(systemName: vimEnabled ? "keyboard.fill" : "keyboard")
                }
                .help("Toggle Vim Modal Keybindings (Cmd + Option + V)")
                
                Button(action: copyForSubstack) {
                    Image(systemName: "doc.on.clipboard")
                }
                .help("Copy Formatted Text for Substack / Rich Text (Cmd + Shift + C)")
                .disabled(selectedFileURL == nil)
                
                Button(action: { showPublishingModal.toggle() }) {
                    Image(systemName: "paperplane")
                }
                .help("Publish Document to WordPress / Substack Webhook (Cmd + Shift + P)")
                .disabled(selectedFileURL == nil)
                
                Button(action: { isHemingwayMode.toggle() }) {
                    Image(systemName: isHemingwayMode ? "pencil.slash" : "pencil")
                }
                .help("Toggle Zen Hemingway First-Draft Mode (Cmd + Shift + H)")
                
                Button(action: exportToEPUB) {
                    Image(systemName: "book")
                }
                .help("Export Document to EPUB eBook (Cmd + Shift + E)")
                .disabled(selectedFileURL == nil)
                
                Button(action: exportToPDF) {
                    Image(systemName: "doc.badge.arrow.up")
                }
                .help("Export Document to PDF (Cmd + E)")
                .disabled(selectedFileURL == nil)
            }
        }
        // Keyboard Shortcuts
        .customKeyShortcut("\\", modifiers: [.command]) {
            withAnimation { showSidebar.toggle() }
        }
        .customKeyShortcut("o", modifiers: [.command, .option]) {
            withAnimation { showOutline.toggle() }
        }
        .customKeyShortcut("p", modifiers: [.command, .option]) {
            withAnimation { showPreview.toggle() }
        }
        .customKeyShortcut("i", modifiers: [.command, .option]) {
            withAnimation { showInspector.toggle() }
        }
        .customKeyShortcut("g", modifiers: [.command, .option]) {
            showGraphModal.toggle()
        }
        .customKeyShortcut("[", modifiers: [.command]) {
            if let previous = navHistory.goBack() { selectedFileURL = previous }
        }
        .customKeyShortcut("]", modifiers: [.command]) {
            if let next = navHistory.goForward() { selectedFileURL = next }
        }
        .customKeyShortcut("f", modifiers: [.command, .shift]) {
            isFocusMode.toggle()
        }
        .customKeyShortcut("s", modifiers: [.command, .shift]) {
            soundEnabled.toggle()
        }
        .customKeyShortcut("v", modifiers: [.command, .option]) {
            vimEnabled.toggle()
        }
        .customKeyShortcut("c", modifiers: [.command, .shift]) {
            copyForSubstack()
        }
        .customKeyShortcut("y", modifiers: [.command, .shift]) {
            isTypewriterMode.toggle()
        }
        .customKeyShortcut("t", modifiers: [.command, .shift]) {
            insertTableTemplate()
        }
        .customKeyShortcut("n", modifiers: [.command]) {
            createNewFile()
        }
        .customKeyShortcut("s", modifiers: [.command]) {
            saveCurrentFile()
        }
        .customKeyShortcut("s", modifiers: [.command, .shift]) {
            saveFileAs()
        }
        .customKeyShortcut("f", modifiers: [.command]) {
            withAnimation { showSearchReplaceBar.toggle() }
        }
        .customKeyShortcut("f", modifiers: [.command, .shift, .option]) {
            showWorkspaceSearch.toggle()
        }
        .customKeyShortcut("k", modifiers: [.command, .shift]) {
            showTypingTutor.toggle()
        }
        .customKeyShortcut("w", modifiers: [.command, .shift]) {
            exportToHTML()
        }
        .customKeyShortcut("w", modifiers: [.command]) {
            closeCurrentFile()
        }
        .customKeyShortcut("e", modifiers: [.command]) {
            exportToPDF()
        }
        .customKeyShortcut("h", modifiers: [.command, .shift]) {
            isHemingwayMode.toggle()
        }
        .customKeyShortcut("e", modifiers: [.command, .shift]) {
            exportToEPUB()
        }
        .customKeyShortcut("\\", modifiers: [.command, .option]) {
            withAnimation { showSplitView.toggle() }
        }
        .onChange(of: selectedFileURL) { _, newURL in
            navHistory.navigateTo(url: newURL)
            loadFileContent(from: newURL)
            backlinksManager.scanBacklinks(for: newURL, in: files)
            snapshotManager.loadSnapshots(for: newURL)
        }
        .onChange(of: markdownText) { _, _ in
            saveCurrentFile()
        }
        .onAppear {
            loadDefaultFolder()
            backlinksManager.scanBacklinks(for: selectedFileURL, in: files)
            snapshotManager.loadSnapshots(for: selectedFileURL)
        }
        .sheet(isPresented: $showPublishingModal) {
            PublishingView(
                markdownText: markdownText,
                fileTitle: selectedFileURL?.deletingPathExtension().lastPathComponent ?? "Untitled"
            )
        }
        .sheet(isPresented: $showGraphModal) {
            GraphView(
                files: files,
                currentFileURL: selectedFileURL,
                onSelectNote: { fileURL in
                    selectedFileURL = fileURL
                }
            )
        }
        .sheet(isPresented: $showWorkspaceSearch) {
            WorkspaceSearchView(
                files: files,
                isPresented: $showWorkspaceSearch,
                onSelectNote: { fileURL in
                    selectedFileURL = fileURL
                }
            )
        }
        .sheet(isPresented: $showTypingTutor) {
            TypingTutorView(isPresented: $showTypingTutor)
        }
    }
    
    private func loadFileContent(from url: URL?) {
        guard let url = url else {
            markdownText = ""
            return
        }
        
        do {
            let content = try String(contentsOf: url, encoding: .utf8)
            markdownText = content.replacingOccurrences(of: "\r\n", with: "\n")
            vimEngine.reset()
        } catch {
            print("Error loading note content: \(error.localizedDescription)")
        }
    }
    
    private var wordCount: Int {
        let words = markdownText.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        return words.count
    }
    
    private func insertTableTemplate() {
        let tableTemplate = """
        
        | Header 1 | Header 2 | Header 3 |
        | :--- | :---: | ---: |
        | Cell 1 | Cell 2 | Cell 3 |
        | Cell 4 | Cell 5 | Cell 6 |
        
        """
        markdownText += tableTemplate
    }
    
    private func openInternalNote(named title: String) {
        let targetName = title.lowercased().replacingOccurrences(of: " ", with: "")
        if let match = files.first(where: { file in
            let name = file.deletingPathExtension().lastPathComponent.lowercased().replacingOccurrences(of: " ", with: "")
            return name == targetName
        }) {
            selectedFileURL = match
        } else {
            print("Note '\(title)' not found in current workspace.")
        }
    }
    
    private func createNewFile() {
        let folder = selectedFolderURL ?? URL(fileURLWithPath: "/Users/onyx/workspace/gemini/KunKad")
        let filename = "Untitled_\(Int(Date().timeIntervalSince1970)).md"
        let newURL = folder.appendingPathComponent(filename)
        let initialText = "# New Document\n\nStart writing here...\n"
        
        do {
            try initialText.write(to: newURL, atomically: true, encoding: .utf8)
            files.append(newURL)
            selectedFileURL = newURL
            markdownText = initialText
        } catch {
            print("Error creating new file: \(error.localizedDescription)")
        }
    }
    
    private func saveCurrentFile() {
        guard let url = selectedFileURL else { return }
        do {
            try AtomicFileManager.writeAtomic(content: markdownText, to: url)
        } catch {
            print("Error auto-saving note: \(error.localizedDescription)")
        }
    }
    
    private func saveFileAs() {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.plainText]
        savePanel.nameFieldStringValue = selectedFileURL?.lastPathComponent ?? "Untitled.md"
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            do {
                try markdownText.write(to: url, atomically: true, encoding: .utf8)
                if !files.contains(url) {
                    files.append(url)
                }
                selectedFileURL = url
            } catch {
                print("Error in Save As: \(error.localizedDescription)")
            }
        }
    }
    
    private func closeCurrentFile() {
        saveCurrentFile()
        selectedFileURL = nil
        markdownText = ""
    }
    
    private func performFindNext() {
        guard !findText.isEmpty else { return }
        // Triggers search match highlight
    }
    
    private func performReplace() {
        guard !findText.isEmpty else { return }
        if let range = markdownText.range(of: findText) {
            markdownText.replaceSubrange(range, with: replaceText)
        }
    }
    
    private func performReplaceAll() {
        guard !findText.isEmpty else { return }
        markdownText = markdownText.replacingOccurrences(of: findText, with: replaceText)
    }
    
    private func exportToHTML() {
        guard let fileURL = selectedFileURL else { return }
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.html]
        savePanel.nameFieldStringValue = fileURL.deletingPathExtension().appendingPathExtension("html").lastPathComponent
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            let body = markdownToHTML(markdownText)
            let fullHTML = """
            <!DOCTYPE html>
            <html>
            <head>
                <meta charset="utf-8">
                <title>\(fileURL.deletingPathExtension().lastPathComponent)</title>
                <style>
                    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; line-height: 1.6; max-width: 800px; margin: 40px auto; padding: 0 20px; color: #222; }
                    h1, h2, h3 { color: #111; }
                    code { background: #f4f4f4; padding: 2px 6px; border-radius: 4px; font-family: monospace; }
                    pre { background: #f4f4f4; padding: 12px; border-radius: 6px; overflow-x: auto; }
                </style>
            </head>
            <body>
                \(body)
            </body>
            </html>
            """
            try? fullHTML.write(to: url, atomically: true, encoding: .utf8)
        }
    }
    
    private func copyForSubstack() {
        guard !markdownText.isEmpty else { return }
        
        // Convert Markdown to basic HTML string
        let htmlBody = markdownToHTML(markdownText)
        let fullHTML = "<html><body>\(htmlBody)</body></html>"
        
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        
        // Write both HTML and Plain Text types to pasteboard
        pasteboard.setString(fullHTML, forType: .html)
        pasteboard.setString(markdownText, forType: .string)
    }
    
    private func markdownToHTML(_ md: String) -> String {
        var result = ""
        let lines = md.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("# ") {
                result += "<h1>\(trimmed.dropFirst(2))</h1>"
            } else if trimmed.hasPrefix("## ") {
                result += "<h2>\(trimmed.dropFirst(3))</h2>"
            } else if trimmed.hasPrefix("### ") {
                result += "<h3>\(trimmed.dropFirst(4))</h3>"
            } else if trimmed.isEmpty {
                result += "<br>"
            } else {
                result += "<p>\(trimmed)</p>"
            }
        }
        return result
    }
    
    private func exportToEPUB() {
        guard let fileURL = selectedFileURL else { return }
        
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.epub]
        savePanel.nameFieldStringValue = fileURL.deletingPathExtension().appendingPathExtension("epub").lastPathComponent
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            let title = fileURL.deletingPathExtension().lastPathComponent
            _ = EPUBExporter.exportToEPUB(markdownText: markdownText, title: title, saveURL: url)
        }
    }
    
    private func exportToPDF() {
        guard let fileURL = selectedFileURL else { return }
        
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.pdf]
        savePanel.nameFieldStringValue = fileURL.deletingPathExtension().appendingPathExtension("pdf").lastPathComponent
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            pdfExportTrigger.trigger(url: url)
        }
    }
    
    private func loadDefaultFolder() {
        let defaultPath = "/Users/onyx/workspace/gemini/KunKad"
        let folderURL = URL(fileURLWithPath: defaultPath)
        selectedFolderURL = folderURL
        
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
            
            files = tempFiles.sorted {
                let date1 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date.distantPast
                let date2 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date.distantPast
                return date1 > date2
            }
            
            if selectedFileURL == nil || !files.contains(selectedFileURL!) {
                selectedFileURL = files.first
            }
            if let firstFile = selectedFileURL {
                loadFileContent(from: firstFile)
            }
        } catch {
            print("Error auto-loading default workspace folder: \(error.localizedDescription)")
        }
    }
}

struct VimStatusHUD: View {
    @Binding var vimEnabled: Bool
    @ObservedObject var vimEngine: VimEngine
    @Binding var soundEnabled: Bool
    
    var body: some View {
        Button(action: { vimEnabled.toggle() }) {
            HStack(spacing: 8) {
                Text(vimEnabled ? vimEngine.statusString : "-- STANDARD --")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(vimEnabled ? (vimEngine.mode == .normal ? .accentColor : .primary) : .secondary)
                
                Image(systemName: vimEnabled ? "keyboard.fill" : "keyboard")
                    .font(.system(size: 10))
                    .foregroundColor(vimEnabled ? .primary : .secondary)
            }
            .padding(.horizontal, 10)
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
        }
        .buttonStyle(.plain)
        .help("Toggle Vim Keybindings (Cmd+Option+V)")
    }
}

extension View {
    func customKeyShortcut(_ key: Character, modifiers: EventModifiers, action: @escaping () -> Void) -> some View {
        self.background(
            Button(action: action) {
                EmptyView()
            }
            .keyboardShortcut(KeyEquivalent(key), modifiers: modifiers)
            .opacity(0)
            .allowsHitTesting(false)
        )
    }
}
