# KunKad Design System

The design constitution. Every UI decision calibrates against this file.
Established by /plan-design-review on 2026-07-07 (design doc: `~/.gstack/projects/kunkad/onyx-main-design-20260707-011756.md`).

## Identity

KunKad is an instrument, not a tool. The page is the product; the interface disappears; the sound is the soul. Anything that adds latency or visual noise loses, even if useful. The design *is* the removal — no decoration, no cards, no icons-as-ornament, ever.

## Hierarchy

Page → text → (on mouse move) status strip + traffic lights → (⌘\) sidebar.
While typing, only the page exists.

## Typography

| Role | Face | Size/Leading | Notes |
|------|------|--------------|-------|
| Page | **Literata** (bundled, SIL) | 20px / 1.65 | ~60ch measure, paragraph spacing (no indents); fallback Iowan Old Style, Georgia |
| Chrome (strip, sidebar, banners) | **IBM Plex Mono** | 12px | chrome speaks mono, the page speaks serif |

Never system-ui as a primary face.

## Color

CSS variables only. One accent, used for the caret and focus dot ONLY.

| Token | Light | Dark |
|-------|-------|------|
| `--paper` | `#FAF9F5` | `#191713` |
| `--ink` | `#1B1A17` | `#E8E4DA` |
| `--dim` | ink @ 32% (floor WCAG 3:1) | ink @ 40% |
| `--sidebar` | `#F2F0EA` | `#1F1D18` |
| `--hairline` | `#DEDAD0` | tuned |
| `--accent` | `#B04A3A` (ribbon red) | tuned for dark |

Dark mode follows system appearance; no manual toggle in v1.

## Motion

- Chrome fades OUT on first keystroke (~200ms ease-out); IN on any mouse move; never fades while pointer is over the sidebar.
- Focus dim: ~200ms ease. Never snaps.
- Typewriter scroll: rAF-batched, ~120ms settle.
- System Reduce Motion: all fades instant, typewriter scroll becomes plain scroll.
- First session only: strip visible until first keystroke (shortcut discovery).

## Components

- **Sidebar:** 232px panel in a permanently reserved left lane (256px incl. gutter), so the writing column sits in the pane to its right and toggling the sidebar never shifts the text — it fills the reserved lane. Below 700px the lane collapses and the sidebar overlays instead. It lists only the **open documents** (newest first), not the folder — a file joins the list when opened (⌘O / ⌘N / Save As) and leaves it on close (⌘W); closing the active one activates the next open document, like closing a tab. Plain text list, filename only, active file = ink weight not background. Empty: "No open files" dimmed. Discovery of files on disk is via ⌘O. Access: a visible toggle icon top-left shows/hides it, and it stays in that state — no auto-hide; ⌘\ and the View menu drive the same toggle. The icon fades with the chrome while typing, returns on mouse move.
- **Status strip:** bottom, right-aligned, mono: `filename · 412 words · focus ● · ♪ olympia`. Hover-only, with one exception: notices auto-reveal ~5s, persist on next hover until dismissed. Never modal.
- **Read-only banner:** persistent single line, chrome mono, copyable page, caret suppressed, actions: "Edit a copy" / "Open in default editor". Never an alert box.
- **First-run scene:** empty paper page, one centered serif line ("Choose where your writing lives"), one action → native panel. Never a bare dialog on grey.

## Focus mode

Focus unit = smallest block containing the caret (paragraph / list item / quote paragraph / whole code fence). Headings stay lit with their following block. Sentence-level focus: out of v1.

## Voice (copy rules)

Utility language: orientation, status, action. No mood copy, no exclamation points, no "Welcome to". Notices name the fact and the artifact: "Edited elsewhere — saved a copy as name.conflict.md".

## Accessibility commitments

- Keyboard map: ⌘\ sidebar · ⌘N new · ⌘D focus · ⌘⇧M sound · ⌘O open · arrows in sidebar.
- Sound is enhancement, never load-bearing — 100% usable muted; every sonic event has a visual counterpart.
- VoiceOver: sidebar is a semantic list; banners announced; standard text semantics in the editor.
- Window: 60ch column centered at any width; min 520×400; sidebar auto-overlays below 700px.
