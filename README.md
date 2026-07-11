<div align="center">

<img src="docs/logo.png" alt="KunKad" width="128" height="128" />

# KunKad

**A minimal macOS markdown editor built for writing, not tooling.**

*The page is the product · the interface disappears · the typewriter sound is the soul.*

<br />

[![Platform](https://img.shields.io/badge/platform-macOS-000000?logo=apple&logoColor=white)](https://github.com/clawedcode-git/kunkad)
[![Built with Tauri](https://img.shields.io/badge/Tauri-2-24C8DB?logo=tauri&logoColor=white)](https://tauri.app)
[![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org)
[![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white)](https://www.rust-lang.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-b04a3a.svg)](LICENSE)

</div>

---

## ✨ What it is

- 🎯 **Focus mode** — everything dims except the block you're writing (⌘D).
- 🌫️ **Disappearing chrome** — while you type, only the page exists; the status
  strip, traffic lights, and sidebar toggle return on the first mouse move.
- ⌨️ **Typewriter sounds** — pre-decoded audio sprites played at interactive
  latency, so each keystroke lands with the sound — held Backspace clicks per
  character erased. Toggle from **Sound ▸ Typing Sounds** or ⌘⇧M; the choice
  persists.
- 🔎 **Findable page** — a faint frame appears around the writing column on
  mouse-over, so the editable region is discoverable on an otherwise
  borderless page.
- 📄 **Your files stay yours** — plain `.md` on disk, atomic writes, and a
  read-only guard that never rewrites front matter, HTML, footnotes, or
  wiki-links behind your back.

## ⌨️ Keyboard

| Shortcut | Action |
|:--------:|--------|
| ⌘N | New draft |
| ⌘O | Open… |
| ⌘S | Save |
| ⌘⇧S | Save As… |
| ⌘W | Close |
| ⌘\ | Toggle sidebar |
| ⌘D | Focus mode |
| ⌘⇧M | Mute / unmute sound |

## 🧱 Built with

**Tauri 2** (Rust shell) · **Vite** · **TypeScript** · **Milkdown** (ProseMirror) · **WebAudio**

Bundled typefaces: **Literata** for the page, **IBM Plex Mono** for the chrome.

## 🛠️ Develop

```sh
bun install
bun run tauri dev      # run the app
bun run test           # TypeScript tests (Vitest)
cargo test --manifest-path src-tauri/Cargo.toml
bun run tauri build    # produce the .app / .dmg
```

## 🎨 Design

See **[DESIGN.md](DESIGN.md)** for the design constitution every UI decision
calibrates against.

## 📜 License

[MIT](LICENSE) © 2026 ClawedCode
