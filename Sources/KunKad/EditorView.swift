import SwiftUI
import AppKit

struct EditorView: NSViewRepresentable {
    @Binding var text: String
    @Binding var targetLine: Int?
    @ObservedObject var vimEngine: VimEngine
    var isFocusMode: Bool
    var soundEnabled: Bool
    var vimEnabled: Bool
    var isTypewriterMode: Bool = true
    var isHemingwayMode: Bool = false
    var fileURL: URL?
    var theme: AppTheme = .system
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = false // Ultra-minimalist: no scrollbars
        scrollView.hasHorizontalScroller = false
        scrollView.drawsBackground = false
        
        let contentSize = scrollView.contentSize
        
        let textView = VimTextView(frame: NSRect(x: 0, y: 0, width: contentSize.width, height: contentSize.height))
        textView.autoresizingMask = [.width]
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.minSize = NSSize(width: 0, height: contentSize.height)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.drawsBackground = false
        textView.textColor = .textColor
        textView.isEditable = true
        textView.isSelectable = true
        
        // Font & Paragraph styling for modern aesthetics
        textView.font = NSFont.monospacedSystemFont(ofSize: 15, weight: .regular)
        textView.textContainer?.containerSize = NSSize(width: contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        
        // Set padding
        textView.textContainerInset = NSSize(width: 40, height: 40)
        
        // Setup Vim engine connection
        textView.vimEngine = vimEngine
        textView.soundEnabled = soundEnabled
        textView.vimEnabled = vimEnabled
        
        textView.delegate = context.coordinator
        scrollView.documentView = textView
        
        context.coordinator.textView = textView
        context.coordinator.scrollView = scrollView
        
        // Initial text load
        textView.string = text
        context.coordinator.applyFocusStyling()
        
        // Auto-focus on launch
        DispatchQueue.main.async {
            textView.window?.makeFirstResponder(textView)
        }
        
        return scrollView
    }
    
    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? VimTextView else { return }
        
        // Update Vim and Sound toggles
        textView.vimEngine = vimEngine
        textView.soundEnabled = soundEnabled
        textView.vimEnabled = vimEnabled
        textView.isHemingwayMode = isHemingwayMode
        textView.isEditable = true
        textView.isSelectable = true
        
        // Force refresh text content if the active file switched
        let fileSwitched = fileURL != context.coordinator.lastLoadedURL
        
        // Update text if changed externally (i.e. not during active typing)
        if fileSwitched || (textView.string != text && textView.window?.firstResponder != textView) {
            let selectedRange = textView.selectedRange()
            textView.string = text
            // Restore selection or adapt to text length changes
            let location = fileSwitched ? 0 : min(selectedRange.location, text.count)
            textView.setSelectedRange(NSRange(location: location, length: 0))
            
            context.coordinator.lastLoadedURL = fileURL
            context.coordinator.applyFocusStyling()
        }
        
        // Reset typing flag
        context.coordinator.isTyping = false
        
        // Apply theme colors
        context.coordinator.theme = theme
        context.coordinator.isTypewriterMode = isTypewriterMode
        
        // Apply focus styling if focus mode changes
        context.coordinator.isFocusMode = isFocusMode
        context.coordinator.applyFocusStyling()
        
        // Scroll to target line if requested
        if let line = targetLine {
            context.coordinator.scrollToLine(line)
            DispatchQueue.main.async {
                self.targetLine = nil
            }
        }
    }
    
    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: EditorView
        var textView: VimTextView?
        var scrollView: NSScrollView?
        var isFocusMode: Bool = true
        var isTypewriterMode: Bool = true
        var isTyping: Bool = false
        var lastLoadedURL: URL? = nil
        var theme: AppTheme = .system
        
        init(_ parent: EditorView) {
            self.parent = parent
            self.isFocusMode = parent.isFocusMode
            self.isTypewriterMode = parent.isTypewriterMode
            self.lastLoadedURL = parent.fileURL
            self.theme = parent.theme
        }
        
        func textDidChange(_ notification: Notification) {
            guard let textView = textView else { return }
            isTyping = true
            parent.text = textView.string
            
            if isTypewriterMode {
                centerCursor()
            }
            applyFocusStyling()
        }
        
        func textViewDidChangeSelection(_ notification: Notification) {
            applyFocusStyling()
            centerCursor()
        }
        
        // Vertically centers the cursor (Typewriter mode)
        func centerCursor() {
            guard let textView = textView, let scrollView = scrollView else { return }
            
            let selectedRange = textView.selectedRange()
            guard selectedRange.length == 0 else { return } // Do not center when selecting blocks
            
            // Find current cursor rect
            guard let layoutManager = textView.layoutManager,
                  let _ = textView.textContainer else { return }
            
            let glyphIndex = layoutManager.glyphIndexForCharacter(at: selectedRange.location)
            let rect = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: nil)
            
            // Convert rect coordinates to scrollview coordinate space
            let containerOrigin = textView.textContainerOrigin
            let cursorY = rect.origin.y + containerOrigin.y
            
            let visibleHeight = scrollView.contentView.bounds.height
            let targetY = cursorY - (visibleHeight / 2) + (rect.height / 2)
            
            // Smoothly or instantly scroll to the centered position
            let currentScrollPoint = scrollView.contentView.bounds.origin
            if abs(currentScrollPoint.y - targetY) > 2 {
                let newPoint = NSPoint(x: 0, y: max(0, targetY))
                scrollView.contentView.scroll(to: newPoint)
                scrollView.reflectScrolledClipView(scrollView.contentView)
            }
        }
        
        func scrollToLine(_ lineNumber: Int) {
            guard let textView = textView else { return }
            let lines = textView.string.components(separatedBy: .newlines)
            guard lineNumber >= 0 && lineNumber < lines.count else { return }
            
            var characterIndex = 0
            for i in 0..<lineNumber {
                characterIndex += lines[i].count + 1
            }
            let targetRange = NSRange(location: characterIndex, length: 0)
            textView.setSelectedRange(targetRange)
            textView.scrollRangeToVisible(targetRange)
            centerCursor()
            applyFocusStyling()
        }
        
        // Active Line Highlight & Dimming Focus
        func applyFocusStyling() {
            guard let textView = textView else { return }
            let textLength = textView.string.count
            guard textLength > 0 else { return }
            
            textView.undoManager?.disableUndoRegistration()
            defer {
                textView.undoManager?.enableUndoRegistration()
            }
            
            let fullRange = NSRange(location: 0, length: textLength)
            
            let activeColor: NSColor
            let dimmedColor: NSColor
            
            if theme == .system {
                activeColor = NSColor.labelColor
                dimmedColor = NSColor.labelColor.withAlphaComponent(0.35)
            } else {
                activeColor = theme.textColor
                dimmedColor = theme.textColor.withAlphaComponent(0.35)
            }
            
            if !isFocusMode {
                textView.textStorage?.addAttribute(.foregroundColor, value: activeColor, range: fullRange)
                return
            }
            
            let selectedRange = textView.selectedRange()
            let nsString = textView.string as NSString
            let activeLineRange = nsString.lineRange(for: selectedRange)
            
            textView.textStorage?.addAttribute(.foregroundColor, value: dimmedColor, range: fullRange)
            textView.textStorage?.addAttribute(.foregroundColor, value: activeColor, range: activeLineRange)
        }
    }
}

// Custom NSTextView to intercept keyboard inputs
class VimTextView: NSTextView {
    var vimEngine: VimEngine?
    var soundEnabled: Bool = true
    var vimEnabled: Bool = false
    var isHemingwayMode: Bool = false
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override var canBecomeKeyView: Bool {
        return true
    }
    
    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        self.window?.makeFirstResponder(self)
    }
    
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if sender.draggingPasteboard.types?.contains(.fileURL) == true {
            return .copy
        }
        return super.draggingEntered(sender)
    }
    
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard let board = sender.draggingPasteboard.propertyList(forType: NSPasteboard.PasteboardType(rawValue: "NSFilenamesPboardType")) as? [String],
              let firstFile = board.first else {
            return super.performDragOperation(sender)
        }
        
        let sourceURL = URL(fileURLWithPath: firstFile)
        let ext = sourceURL.pathExtension.lowercased()
        if ["png", "jpg", "jpeg", "gif", "webp", "svg"].contains(ext) {
            let assetsDir = URL(fileURLWithPath: "/Users/onyx/workspace/gemini/KunKad/assets")
            try? FileManager.default.createDirectory(at: assetsDir, withIntermediateDirectories: true)
            
            let destURL = assetsDir.appendingPathComponent(sourceURL.lastPathComponent)
            try? FileManager.default.copyItem(at: sourceURL, to: destURL)
            
            let imageMarkdown = "\n![[assets/\(sourceURL.lastPathComponent)]]\n"
            self.insertText(imageMarkdown, replacementRange: self.selectedRange())
            return true
        }
        return super.performDragOperation(sender)
    }
    
    override func keyDown(with event: NSEvent) {
        // Hemingway Mode: Block Backspace (keyCode 51) and Forward Delete (keyCode 117)
        if isHemingwayMode && (event.keyCode == 51 || event.keyCode == 117) {
            NSSound.beep()
            return
        }
        
        if soundEnabled {
            // Play procedural click sounds
            if event.keyCode == 49 { // Space
                SoundPlayer.shared.playSpace()
            } else if event.keyCode == 36 { // Return
                SoundPlayer.shared.playReturn()
            } else if event.keyCode == 51 { // Delete / Backspace
                SoundPlayer.shared.playBackspace()
            } else {
                // Ignore modifier key presses (Cmd/Ctrl/Alt) for sound
                if !event.modifierFlags.contains(.command) && !event.modifierFlags.contains(.control) && !event.modifierFlags.contains(.option) {
                    SoundPlayer.shared.playClick()
                }
            }
        }
        
        // Pass to VimEngine first (only if Vim is enabled)
        if vimEnabled {
            if let engine = vimEngine, engine.handle(event: event, textView: self) {
                return
            }
        }
        
        super.keyDown(with: event)
    }
    
    // Draw subtle indicator behind active line (optional, but dimming text looks even cleaner)
    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        
        // If we are in focus mode and Vim is active, we can draw a very subtle background for the active line
        guard vimEnabled, let vimEngine = vimEngine, vimEngine.mode == .normal else { return }
        
        // Draw normal cursor block if in Vim normal mode
        let selectedRange = self.selectedRange()
        if selectedRange.length == 0 {
            // Drawing block cursor in Normal mode
            guard let layoutManager = self.layoutManager,
                  let textContainer = self.textContainer else { return }
            
            let rect = layoutManager.boundingRect(forGlyphRange: selectedRange, in: textContainer)
            if rect.width > 0 {
                let cursorRect = NSRect(x: rect.origin.x, y: rect.origin.y, width: 8, height: rect.height)
                NSColor.textColor.withAlphaComponent(0.4).set()
                let path = NSBezierPath(rect: cursorRect)
                path.fill()
            }
        }
    }
}

// Global appearance check utility helper
extension NSAppearance {
    static var currentGlobalQueueAppearance: NSAppearance? {
        return NSApp?.effectiveAppearance ?? NSAppearance(named: .aqua)
    }
}
