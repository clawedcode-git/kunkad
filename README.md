# KunKad - Ultra-Minimalist macOS Markdown Editor

**KunKad** is a native, ultra-minimalist macOS Markdown writing environment engineered in Swift and SwiftUI. It combines distraction-free focus modes, Vim keybindings, procedural mechanical keyclick audio, live WebKit previewing, and an extensive authoring & publishing suite.

---

## ✨ Key Features

### ✍️ Writing & Distraction-Free Focus
- **Focus Mode (`Cmd+Shift+F`)**: Vertically centered cursor auto-scrolling with active paragraph highlighting and background text dimming.
- **Typewriter Scrolling (`Cmd+Shift+Y`)**: Locks the active line at 50% vertical window height while typing.
- **Zen / Hemingway First-Draft Mode (`Cmd+Shift+H`)**: Blocks the Backspace / Delete keys to force first draft writing momentum.
- **Vim Emulation Engine**: Toggleable Vim keybindings (`i`, `a`, `o`, `h/j/k/l`, `w/b`, `dd`, `u`).
- **Procedural Mechanical Keyclick Audio**: Synthesizes keyclick audio via `AVAudioEngine` with customizable switch profiles (**Cherry MX Blue**, **Cherry MX Brown**, **Topre Thock**).
- **5 Aesthetic Themes**: **Nord**, **Dracula**, **Solarized Dark**, **Sepia**, and **System Default**.

### 📂 Organization & Knowledge Management
- **Document Outline / TOC (`Cmd+Option+O`)**: Auto-extracted header tree for 1-click section jumps.
- **Navigation History (`Cmd+[` / `Cmd+]`)**: Back / Forward note navigation history stack.
- **Internal Note Links (`[[Note Title]]`)**: Inter-note hyperlinking with live preview navigation.
- **Backlinks & Note Relationship Tracker**: Incoming links list showing all documents referencing the current note.
- **Interactive Visual Note Graph (`Cmd+Option+G`)**: 2D canvas displaying workspace node connections.
- **Reference Inspector (`Cmd+Option+I`)**: Collapsible panel with document stats, Flesch-Kincaid readability scoring, revision snapshots, and research scratchpad.

### 📤 Export & Web Publishing
- **Copy for Substack (`Cmd+Shift+C`)**: Converts Markdown into formatted HTML & RTF on `NSPasteboard`.
- **EPUB eBook Exporter (`Cmd+Shift+E`)**: Package Markdown directly into `.epub` eBooks for Apple Books & Kindle.
- **Export to PDF (`Cmd+E`)**: Print-ready PDF export via WebKit engine.
- **Direct Web Publishing Modal (`Cmd+Shift+P`)**: Modal for publishing to WordPress REST API, Substack webhooks, or Medium drafts.
- **macOS Shortcuts Integration (`kunkad://quicknote`)**: System URL scheme handler for triggering instant note creation from Apple Shortcuts or Raycast.

---

## ⌨️ Keyboard Shortcuts Reference

| Shortcut | Action |
| :--- | :--- |
| `Cmd + \` | Toggle File Sidebar |
| `Cmd + Option + O` | Toggle Document Outline (TOC) |
| `Cmd + Option + P` | Toggle Live Web Preview |
| `Cmd + Option + I` | Toggle Reference Inspector |
| `Cmd + Option + G` | Open Note Relationship Graph |
| `Cmd + Option + \` | Toggle Split Dual-Editor View |
| `Cmd + [ / ]` | Go Back / Forward in Note History |
| `Cmd + Shift + F` | Toggle Focus Mode (Line Highlight) |
| `Cmd + Shift + Y` | Toggle Typewriter Scrolling Mode |
| `Cmd + Shift + H` | Toggle Zen / Hemingway Mode (No Delete) |
| `Cmd + Shift + S` | Toggle Keyclick Audio |
| `Cmd + Option + V` | Toggle Vim Keybindings |
| `Cmd + Shift + T` | Insert Markdown Table Template |
| `Cmd + Shift + C` | Copy Formatted Text for Substack |
| `Cmd + Shift + P` | Open Direct Web Publishing Modal |
| `Cmd + Shift + E` | Export to EPUB eBook |
| `Cmd + E` | Export to PDF |

---

## 🛠️ Building & Running Locally

### Prerequisites
- macOS 14.0+
- Swift 5.9+ CLI tools

### Commands
```bash
# Build debug binary
make build

# Build standalone macOS application bundle (.app)
make bundle

# Launch application
open build/KunKad.app
```

---

## 📜 License
MIT License. Crafted with precision for writers.
