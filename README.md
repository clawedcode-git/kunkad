<div align="center">

<img src="docs/logo.png" alt="KunKad" width="128" height="128" />

# KunKad

**A minimal macOS markdown editor built for writing, not tooling.**

*The page is the product · the interface disappears · the typewriter sound is the soul.*

<br />

![platform: macOS](docs/badges/platform-macos.svg)
&nbsp;![built with: Tauri 2](docs/badges/tauri.svg)
&nbsp;![language: TypeScript](docs/badges/typescript.svg)
&nbsp;![shell: Rust](docs/badges/rust.svg)
&nbsp;[![license: MIT](docs/badges/license-mit.svg)](LICENSE)

<br />

<img src="docs/screenshot.png" alt="KunKad — the writing column on a clean page, with the focus block sharp and the status strip quietly present" width="820" />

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

## ⬇️ Install

Grab the latest `KunKad_x.y.z_aarch64.dmg` from the
[**Releases**](https://github.com/clawedcode-git/kunkad/releases) page (Apple
Silicon), open it, and drag **KunKad** to Applications.

> [!NOTE]
> The DMG is **unsigned and unnotarized** (no Apple Developer signing set up),
> so Gatekeeper warns on first launch. Right-click the app → **Open**, then
> confirm — or run `xattr -dr com.apple.quarantine /Applications/KunKad.app`.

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
bun run tauri build    # produce the .app / .dmg (unsigned)
bun run release:mac    # signed + notarized + stapled (needs Apple creds)
```

For a build that opens without a Gatekeeper prompt, see
**[docs/SIGNING.md](docs/SIGNING.md)** — the build signs, notarizes, and staples
automatically once your Apple Developer credentials are in the environment.

## 🎨 Design

See **[DESIGN.md](DESIGN.md)** for the design constitution every UI decision
calibrates against.

## 📜 License

[MIT](LICENSE) © 2026 ClawedCode
