import AppKit

enum VimMode {
    case normal
    case insert
}

class VimEngine: ObservableObject {
    @Published var mode: VimMode = .insert
    @Published var statusString: String = "-- INSERT --"
    
    private var pendingKey: String? = nil
    
    func reset() {
        mode = .insert
        statusString = "-- INSERT --"
        pendingKey = nil
    }
    
    func handle(event: NSEvent, textView: NSTextView) -> Bool {
        // Fallback for standard macOS Command key actions (e.g. Cmd+S, Cmd+Z, Cmd+Q)
        if event.modifierFlags.contains(.command) || event.modifierFlags.contains(.control) {
            return false
        }
        
        let characters = event.charactersIgnoringModifiers ?? ""
        if characters.isEmpty {
            return false
        }
        
        let key = characters
        
        // Escape key handling to exit insert mode
        if event.keyCode == 53 { // ESC
            if mode == .insert {
                switchToNormalMode(textView)
                return true
            }
            pendingKey = nil
            return true
        }
        
        if mode == .insert {
            return false
        }
        
        // Normal Mode command processing
        if let pending = pendingKey {
            pendingKey = nil
            if pending == "d" && key == "d" {
                deleteCurrentLine(textView)
                return true
            }
            return true
        }
        
        switch key {
        case "i":
            switchToInsertMode()
            return true
            
        case "a":
            moveCursorRight(textView)
            switchToInsertMode()
            return true
            
        case "A":
            moveCursorToEndOfLine(textView)
            switchToInsertMode()
            return true
            
        case "o":
            insertLineBelowAndInsert(textView)
            return true
            
        case "h":
            moveCursorLeft(textView)
            return true
            
        case "l":
            moveCursorRight(textView)
            return true
            
        case "j":
            moveCursorDown(textView)
            return true
            
        case "k":
            moveCursorUp(textView)
            return true
            
        case "w":
            moveWordForward(textView)
            return true
            
        case "b":
            moveWordBackward(textView)
            return true
            
        case "0":
            moveCursorToStartOfLine(textView)
            return true
            
        case "$":
            moveCursorToEndOfLine(textView)
            return true
            
        case "x":
            deleteCharacterAtCursor(textView)
            return true
            
        case "u":
            textView.undoManager?.undo()
            return true
            
        case "d":
            pendingKey = "d"
            return true
            
        default:
            // Consume key in normal mode to prevent beep sound
            return true
        }
    }
    
    private func switchToInsertMode() {
        mode = .insert
        statusString = "-- INSERT --"
    }
    
    private func switchToNormalMode(_ textView: NSTextView) {
        mode = .normal
        statusString = "-- NORMAL --"
        let range = textView.selectedRange()
        if range.location > 0 && range.length == 0 {
            textView.setSelectedRange(NSRange(location: range.location - 1, length: 0))
        }
    }
    
    private func moveCursorLeft(_ textView: NSTextView) {
        let range = textView.selectedRange()
        if range.location > 0 {
            textView.setSelectedRange(NSRange(location: range.location - 1, length: 0))
            textView.scrollRangeToVisible(textView.selectedRange())
        }
    }
    
    private func moveCursorRight(_ textView: NSTextView) {
        let range = textView.selectedRange()
        if range.location < textView.string.count {
            textView.setSelectedRange(NSRange(location: range.location + 1, length: 0))
            textView.scrollRangeToVisible(textView.selectedRange())
        }
    }
    
    private func moveCursorUp(_ textView: NSTextView) {
        textView.moveUp(nil)
    }
    
    private func moveCursorDown(_ textView: NSTextView) {
        textView.moveDown(nil)
    }
    
    private func moveCursorToStartOfLine(_ textView: NSTextView) {
        textView.moveToBeginningOfLine(nil)
    }
    
    private func moveCursorToEndOfLine(_ textView: NSTextView) {
        textView.moveToEndOfLine(nil)
    }
    
    private func moveWordForward(_ textView: NSTextView) {
        textView.moveWordForward(nil)
    }
    
    private func moveWordBackward(_ textView: NSTextView) {
        textView.moveWordBackward(nil)
    }
    
    private func deleteCharacterAtCursor(_ textView: NSTextView) {
        let range = textView.selectedRange()
        if range.location < textView.string.count {
            let deleteRange = NSRange(location: range.location, length: 1)
            if textView.shouldChangeText(in: deleteRange, replacementString: "") {
                textView.textStorage?.replaceCharacters(in: deleteRange, with: "")
                textView.didChangeText()
            }
        }
    }
    
    private func deleteCurrentLine(_ textView: NSTextView) {
        let text = textView.string as NSString
        let range = textView.selectedRange()
        let lineRange = text.lineRange(for: range)
        
        if textView.shouldChangeText(in: lineRange, replacementString: "") {
            textView.textStorage?.replaceCharacters(in: lineRange, with: "")
            textView.didChangeText()
            
            let newLocation = min(lineRange.location, textView.string.count)
            textView.setSelectedRange(NSRange(location: newLocation, length: 0))
        }
    }
    
    private func insertLineBelowAndInsert(_ textView: NSTextView) {
        let text = textView.string as NSString
        let range = textView.selectedRange()
        let lineRange = text.lineRange(for: range)
        
        let insertIndex = lineRange.upperBound
        let insertRange = NSRange(location: insertIndex, length: 0)
        let newlineString = "\n"
        
        if textView.shouldChangeText(in: insertRange, replacementString: newlineString) {
            textView.textStorage?.replaceCharacters(in: insertRange, with: newlineString)
            textView.didChangeText()
            
            textView.setSelectedRange(NSRange(location: insertIndex + 1, length: 0))
            switchToInsertMode()
        }
    }
}
