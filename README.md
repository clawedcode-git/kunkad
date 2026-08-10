# KunKad - Ultra-Minimalist macOS Markdown Editor

**KunKad** is a native, ultra-minimalist macOS Markdown writing environment engineered in Swift and SwiftUI. It combines distraction-free focus modes, procedural mechanical keyclick audio, live WebKit previewing, an interactive Typing Tutor, zero-data-loss atomic saving, workspace full-text search, and a comprehensive publishing suite.

---

## ✨ Key Features

### ✍️ Writing & Distraction-Free Focus
- **Standard Native macOS Text Engine**: Fluid, responsive text editing with auto-focusing on launch.
- **Focus Mode (`Cmd+Shift+F`)**: Vertically centered cursor auto-scrolling with active paragraph highlighting and background text dimming.
- **Typewriter Scrolling (`Cmd+Shift+Y`)**: Locks the active line at 50% vertical window height while typing.
- **Zen / Hemingway First-Draft Mode (`Cmd+Shift+H`)**: Blocks the Backspace / Delete keys to force first draft writing momentum.
- **Procedural Mechanical Keyclick Audio**: Synthesizes keyclick audio via `AVAudioEngine` with customizable switch profiles (**Cherry MX Blue**, **Cherry MX Brown**, **Topre Thock**).
- **5 Aesthetic Themes**: **Nord**, **Dracula**, **Solarized Dark**, **Sepia**, and **System Default**.

### ⌨️ Typing Tutor & Analytics (`v2.0.0`)
- **Interactive Typing Tutor (`Cmd+Shift+K`)**: Interactive typing practice modal with real-time **WPM** (Words Per Minute) calculation, character-by-character accuracy breakdown, and practice passages.

### 🛡️ Robustness & Search Engine (`v1.7.0` - `v1.9.0`)
- **Zero-Data-Loss Atomic File Writing (`AtomicFileManager.swift`)**: All document saving writes to temporary buffer files before atomic filesystem swaps to eliminate corruption risks.
- **In-Editor Find & Replace (`Cmd+F`)**: Floating bar supporting Find Next, Replace, and Replace All across the active note.
- **Workspace Full-Text Search (`Cmd+Shift+Option+F`)**: Search modal scanning all Markdown files in the workspace directory with line preview jumps.
- **Standalone HTML Exporter (`Cmd+Shift+W`)**: Generates self-contained, responsive HTML webpages with typography styling.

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
| `Cmd + F` | In-Editor Find & Replace Bar |
| `Cmd + Shift + Option + F` | Workspace Full-Text Search Engine |
| `Cmd + Shift + K` | Open Typing Tutor Practice |
| `Cmd + Shift + W` | Export Standalone HTML Webpage |
| `Cmd + Shift + F` | Toggle Focus Mode (Line Highlight) |
| `Cmd + Shift + Y` | Toggle Typewriter Scrolling Mode |
| `Cmd + Shift + H` | Toggle Zen / Hemingway Mode (No Delete) |
| `Cmd + Shift + S` | Toggle Keyclick Audio |
| `Cmd + Shift + T` | Insert Markdown Table Template |
| `Cmd + Shift + C` | Copy Formatted Text for Substack |
| `Cmd + Shift + P` | Open Direct Web Publishing Modal |
| `Cmd + Shift + E` | Export to EPUB eBook |
| `Cmd + E` | Export to PDF |

---

## 🛠️ Building & Running Locally

### Build Commands
```bash
make build    # Compile debug build
make bundle   # Assemble build/KunKad.app bundle
make dmg      # Package compressed build/KunKad.dmg installer
```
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
