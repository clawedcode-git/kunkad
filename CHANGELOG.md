# CHANGELOG & Version History - KunKad

All notable changes, feature releases, and version tags for the **KunKad** macOS Markdown editor are documented below.

---

## 🏷️ Release Map & Tags

### [v1.6.0] - 2026-08-09 (Current Version)
**Phase 6: Draft Momentum & Publishing Suite**
- **Zen / Hemingway First-Draft Mode (`Cmd+Shift+H`)**: Blocks the Delete / Backspace keys (`keyCode 51` & `117`) to force writing momentum without second-guessing.
- **Mechanical Keyboard Sound Engine Profiles**: Switch procedural audio between **Cherry MX Blue** (clicky), **Cherry MX Brown** (tactile), and **Topre Thock** (capacitive thock).
- **Split Dual-Note View (`Cmd+Option+\`)**: Side-by-side dual note editor panes to reference notes while drafting.
- **EPUB eBook Exporter (`Cmd+Shift+E`)**: Package Markdown into `.epub` eBooks for Apple Books & Kindle.
- **App Icon & Bundling**: Edge-to-edge custom macOS icon (`AppIcon.icns`) and 1-click DMG installer (`build/KunKad.dmg`).
- **Toolbar Hover Tooltips**: Descriptive `.help()` labels and shortcuts for all top bar controls.

---

### [v1.5.0] - 2026-08-09
**Phase 5: Author Ergonomics & Revision Suite**
- **Typewriter Scrolling Mode (`Cmd+Shift+Y`)**: Vertical cursor locking at 50% window height for continuous ergonomic writing.
- **Footnotes & Hidden Comments**: `[^1]` footnote parsing, footer rendering, and `%% hidden comments %%` stripping.
- **Revision Snapshots (`SnapshotManager.swift`)**: Save named draft snapshots in the Inspector and restore past versions with 1 click.

---

### [v1.4.0] - 2026-08-09
**Phase 4: Advanced Suite**
- **Interactive Visual Note Graph View (`Cmd+Option+G`)**: 2D node map of workspace note links.
- **Grammar & Readability Analysis**: Flesch-Kincaid reading ease score and grade level breakdown.
- **Image Drag-and-Drop**: Drag images into editor to save assets to `assets/` and insert Markdown image links.

---

### [v1.3.0] - 2026-08-09
**Phase 3: Attachments & Publishing Integration**
- **Attachments & Reference Inspector (`Cmd+Option+I`)**: Collapsible panel for document stats and scratchpad.
- **Backlinks Tracker**: Workspace scanner for incoming `[[Note Title]]` links.
- **Direct Web Publishing Modal (`Cmd+Shift+P`)**: Modal for WordPress REST API and Substack webhooks.
- **macOS Shortcuts Integration**: System URL scheme (`kunkad://quicknote?text=...`) for quick capture.

---

### [v1.2.0] - 2026-08-09
**Phase 2: Mathematical Equations & Goals**
- **Internal Note Links**: `[[Note Title]]` hyperlinking with live navigation.
- **Writing Goals HUD**: Interactive word count target setting with circular progress gauge.
- **TeX / LaTeX Math**: KaTeX rendering for inline `$E=mc^2$` and display `$$...$$` math formulas.
- **Rich Table Generator (`Cmd+Shift+T`)**: GFM table template insertion.

---

### [v1.1.0] - 2026-08-09
**Phase 1: Core Navigation & Aesthetic Presets**
- **Document Outline / TOC (`Cmd+Option+O`)**: Auto-extracted header tree for 1-click jumps.
- **Navigation History (`Cmd+[` / `Cmd+]`)**: Back / Forward note navigation stack.
- **Copy for Substack (`Cmd+Shift+C`)**: Formatted RTF/HTML pasteboard export.
- **5 Theme Presets**: Nord, Solarized Dark, Dracula, Sepia, System.

---

### [v1.0.0] - 2026-08-09
**Initial Core Release**
- Borderless minimalist editor window with centered focus mode, Vim engine support, and procedural sound synthesis.
