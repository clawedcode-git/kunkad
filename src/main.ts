import { open as openDialog, save as saveDialog } from "@tauri-apps/plugin-dialog";
import { listen } from "@tauri-apps/api/event";
import { invoke } from "@tauri-apps/api/core";
import { editorViewCtx, type Editor } from "@milkdown/kit/core";
import { ChromeFade } from "./chrome/fade";
import { NoticeArea } from "./chrome/notice";
import { focusKey } from "./editor/focus-plugin";
import { createEditor } from "./editor/setup";
import { FeelEngine } from "./feel-engine/engine";
import { LatencyHarness, tenKWordDoc } from "./instrumentation/latency";
import { Sidebar } from "./library/sidebar";
import { Autosaver } from "./persistence/autosave";
import { bannerText, inspectMarkdown } from "./persistence/guard";
import { store, type FileEntry } from "./persistence/store";
import "./styles/tokens.css";

/*
 * Boot flow (design doc):
 *
 *   load_config ──▶ folder set? ──no──▶ first-run scene ──▶ choose folder
 *        │              │yes                                     │
 *        │              ▼                                        ▼
 *        │         open last doc (or newest, or ⌘N a fresh untitled)
 *        │              │
 *        ▼              ▼
 *   feel engine    editor + autosave (debounce 1s, flush on blur)
 *                       │
 *          focus: buffer clean & disk newer → reload
 *          save conflict → .conflict.md sidecar + quiet notice
 */

const app = {
  engine: null as FeelEngine | null,
  editor: null as Editor | null,
  folder: null as string | null,
  current: null as FileEntry | null,
  /** The sidebar lists only open documents, newest first — not the folder. */
  openDocs: [] as FileEntry[],
  readOnly: false,
  focusMode: false,
  /** Latest serialized markdown — the source of truth for Save As. */
  lastMarkdown: "",
  editorRoot: null as unknown as HTMLElement,
  strip: null as unknown as HTMLElement,
  stripStatus: null as unknown as HTMLElement,
  banner: null as unknown as HTMLElement,
  sidebar: null as unknown as Sidebar,
  notices: null as unknown as NoticeArea,
  harness: null as unknown as LatencyHarness,
  saver: null as unknown as Autosaver,
  chrome: null as unknown as ChromeFade,
};

function renderStrip(): void {
  if (!app.current) {
    app.stripStatus.textContent = "No document";
    return;
  }
  const words = (app.editorRoot.textContent ?? "").trim().split(/\s+/).filter(Boolean).length;
  const name = app.current.name;
  const sound = app.engine
    ? app.engine.muted
      ? "♪ muted"
      : `♪ ${app.engine.packName}`
    : "♪ failed — typing silently";
  const ro = app.readOnly ? " · read-only" : "";
  const focus = app.focusMode ? " · focus ●" : "";
  app.stripStatus.textContent = `${name}${ro} · ${words} words${focus} · ${sound}`;
}

/** Apply and persist the typing-sound on/off setting, and sync the menu
 *  checkmark so the native "Sound > Typing Sounds" item never drifts. */
function setSoundMuted(muted: boolean): void {
  if (app.engine) app.engine.muted = muted;
  localStorage.setItem("kk-muted", muted ? "1" : "0");
  void invoke("sync_sound_menu", { enabled: !muted });
  renderStrip();
}

type Theme = "system" | "light" | "dark";

/** Apply and persist the appearance, and sync the native "View > Appearance"
 *  checkmarks. "system" clears the override so the OS light/dark preference
 *  (and live changes to it) drive the palette via the media query. */
function setTheme(theme: Theme): void {
  const root = document.documentElement;
  if (theme === "system") root.removeAttribute("data-theme");
  else root.setAttribute("data-theme", theme);
  localStorage.setItem("kk-theme", theme);
  void invoke("sync_theme_menu", { theme });
}

function showBanner(text: string | null): void {
  app.banner.textContent = text ?? "";
  app.banner.classList.toggle("visible", text !== null);
}

/** Repaint the sidebar from the open-documents list. */
function renderSidebar(): void {
  app.sidebar.render(app.openDocs);
  app.sidebar.setActive(app.current?.path ?? null);
}

/** Add (or refresh) a document in the open list, newest first. */
function addOpenDoc(entry: FileEntry): void {
  const i = app.openDocs.findIndex((e) => e.path === entry.path);
  if (i === -1) app.openDocs.unshift(entry);
  else app.openDocs[i] = entry; // keep its place, refresh name/mtime
  renderSidebar();
}

/** Drop a document from the open list (⌘W / a Save As move). */
function removeOpenDoc(path: string): void {
  app.openDocs = app.openDocs.filter((e) => e.path !== path);
  renderSidebar();
}

function applyFocusMode(): void {
  app.editorRoot.classList.toggle("focus-mode", app.focusMode);
  app.editor?.action((ctx) => {
    const view = ctx.get(editorViewCtx);
    view.dispatch(view.state.tr.setMeta(focusKey, app.focusMode));
  });
}

async function mountEditor(markdown: string): Promise<void> {
  app.editor?.destroy();
  app.editorRoot.replaceChildren();
  app.lastMarkdown = markdown;
  const verdict = inspectMarkdown(markdown);
  app.readOnly = verdict.readOnly;
  showBanner(verdict.readOnly ? bannerText(verdict) : null);
  app.editor = await createEditor(app.editorRoot, markdown, {
    readOnly: verdict.readOnly,
    scroller: app.editorRoot,
    onMarkdownChange: (md) => {
      app.lastMarkdown = md;
      if (!app.readOnly) app.saver.changed(md);
      renderStrip();
    },
  });
  if (app.focusMode) applyFocusMode(); // focus mode survives file switches
  (app.editorRoot.querySelector(".ProseMirror") as HTMLElement | null)?.focus();
}

/** Auto-named untitled files have no real name yet — saving one prompts. */
function isUnnamed(name: string): boolean {
  return /^untitled(-\d+)?\.md$/i.test(name);
}

async function openFile(entry: FileEntry): Promise<void> {
  await app.saver.flush(); // never lose the previous file's tail
  const doc = await store.loadDoc(entry.path);
  app.current = entry;
  app.saver.open(entry.path, doc.mtime_ms);
  if (inspectMarkdown(doc.content).readOnly) {
    // Read-only docs never autosave — detach the saver from the file.
    app.saver.open("", doc.mtime_ms);
  }
  await mountEditor(doc.content);
  addOpenDoc(entry);
  renderStrip();
  await store.saveConfig({ folder: app.folder, last_doc: entry.path });
}

async function newFile(): Promise<void> {
  if (!app.folder) return;
  await app.saver.flush();
  const entry = await store.createDoc(app.folder);
  await openFile(entry);
}

/** ⌘O: open any .md on disk, inside or outside the library folder. */
async function openViaDialog(): Promise<void> {
  const picked = await openDialog({
    title: "Open markdown file",
    filters: [{ name: "Markdown", extensions: ["md", "markdown"] }],
  });
  if (typeof picked !== "string") return;
  const mtime = (await store.statMtime(picked)) ?? Date.now();
  await openFile({
    name: picked.split("/").pop() ?? picked,
    path: picked,
    modified_ms: mtime,
  });
}

/** ⌘S: flush now. An untitled doc gets prompted for a real name first. */
async function saveNow(): Promise<void> {
  if (app.readOnly) {
    app.notices.show("Read-only — nothing to save");
    return;
  }
  if (app.current && isUnnamed(app.current.name)) {
    await saveAs();
    return;
  }
  await app.saver.flush();
  app.notices.show("Saved");
}

/**
 * ⌘⇧S / naming an untitled doc: pick a destination, then move there.
 * An untitled placeholder is renamed (no orphan); a named doc is copied,
 * leaving the original — standard Save As.
 */
async function saveAs(): Promise<void> {
  if (!app.current) return;
  await app.saver.flush(); // untitled file holds the latest bytes before the move
  const suggested = isUnnamed(app.current.name) ? "untitled.md" : app.current.name;
  const dest = await saveDialog({
    title: "Save As",
    defaultPath: app.folder ? `${app.folder}/${suggested}` : suggested,
    filters: [{ name: "Markdown", extensions: ["md", "markdown"] }],
  });
  if (typeof dest !== "string") return; // cancelled
  const path = /\.(md|markdown)$/i.test(dest) ? dest : `${dest}.md`;

  const previousPath = app.current.path;
  try {
    let mtime: number;
    let moved = false;
    if (isUnnamed(app.current.name)) {
      mtime = await store.renameDoc(app.current.path, path); // move, no orphan
      moved = true;
    } else {
      const res = await store.saveDoc(path, app.lastMarkdown, null); // copy
      mtime = res.mtime_ms;
    }
    app.current = { name: path.split("/").pop() ?? path, path, modified_ms: mtime };
    app.saver.open(path, mtime);
    await store.saveConfig({ folder: app.folder, last_doc: path });
    // A move replaces the old entry; a copy leaves the original open too.
    if (moved) removeOpenDoc(previousPath);
    addOpenDoc(app.current);
    renderStrip();
    app.notices.show(`Saved as ${app.current.name}`);
  } catch (err) {
    app.notices.show(`Save As failed: ${err}`);
  }
}

/**
 * ⌘W: close the current document. It leaves the sidebar, and — like closing
 * a tab — the next open document takes its place. Closing the last one drops
 * to the empty state.
 */
async function closeDocument(): Promise<void> {
  await app.saver.flush();
  const closing = app.current?.path ?? null;
  if (closing) removeOpenDoc(closing);

  const next = app.openDocs[0];
  if (next) {
    await openFile(next);
    return;
  }

  app.saver.open("", 0);
  app.current = null;
  app.readOnly = false;
  app.editor?.destroy();
  app.editor = null;
  app.lastMarkdown = "";
  showBanner(null);
  app.editorRoot.classList.remove("focus-mode");
  const empty = document.createElement("div");
  empty.id = "empty-state";
  empty.innerHTML = `<p>No document open</p><span>⌘N new · ⌘O open</span>`;
  app.editorRoot.replaceChildren(empty);
  renderSidebar();
  await store.saveConfig({ folder: app.folder, last_doc: null });
  renderStrip();
}

/** ⌘\: toggle the open-documents sidebar. */
function toggleSidebar(): void {
  app.sidebar.toggle();
}

/** ⌘D: toggle focus mode; survives file switches. */
function toggleFocus(): void {
  app.focusMode = !app.focusMode;
  applyFocusMode();
  renderStrip();
}

/** Reload-on-focus, clean buffer only (design doc): dirty never reloads. */
async function maybeReloadFromDisk(): Promise<void> {
  if (!app.current || app.saver.dirty || app.readOnly) return;
  const diskMtime = await store.statMtime(app.current.path);
  const known = app.saver.knownMtimeMs;
  if (diskMtime !== null && known !== null && diskMtime - known > 1) {
    const doc = await store.loadDoc(app.current.path);
    app.saver.adoptDiskState(doc.mtime_ms);
    await mountEditor(doc.content);
    renderStrip();
  }
}

/** First-run scene: the app opens as itself, never a bare dialog on grey. */
function firstRunScene(): Promise<string> {
  return new Promise((resolve) => {
    const scene = document.createElement("div");
    scene.id = "first-run";
    const line = document.createElement("p");
    line.textContent = "Choose where your writing lives";
    const action = document.createElement("button");
    action.textContent = "Choose folder";
    action.addEventListener("click", async () => {
      const picked = await openDialog({ directory: true, title: "Choose your writing folder" });
      if (typeof picked === "string") {
        scene.remove();
        resolve(picked);
      }
    });
    scene.append(line, action);
    document.body.appendChild(scene);
    action.focus();
  });
}

async function boot(): Promise<void> {
  app.editorRoot = document.getElementById("editor")!;
  app.strip = document.getElementById("strip")!;
  app.stripStatus = document.createElement("span");
  app.strip.appendChild(app.stripStatus);
  app.banner = document.getElementById("banner")!;
  app.harness = new LatencyHarness(document.body);
  app.notices = new NoticeArea(app.strip);
  app.sidebar = new Sidebar(document.body, (entry) => void openFile(entry));
  app.chrome = new ChromeFade(app.sidebar.el);
  app.notices.onReveal = () => app.chrome.show();
  app.saver = new Autosaver(
    (path, content, expected) => store.saveDoc(path, content, expected),
    1000,
    () => renderSidebar(),
    (sidecar) => {
      const name = sidecar.split("/").pop();
      app.notices.show(`Edited elsewhere — saved a copy as ${name}`);
    },
    (err) => app.notices.show(`Save failed: ${err}`),
  );

  // Restore the saved appearance and sync the Appearance menu. (index.html
  // already set data-theme pre-paint to avoid a flash; this reasserts it and
  // ticks the right menu item.)
  setTheme((localStorage.getItem("kk-theme") as Theme) ?? "system");

  // The soul loads first; a broken pack degrades to silence with a notice.
  try {
    app.engine = await FeelEngine.load("/soundpacks/olympia");
    app.engine.onKeystroke = app.harness.recordKeystroke;
    app.engine.volume = Number(localStorage.getItem("kk-volume") ?? "1");
    // Restore the persisted typing-sound setting and sync the menu checkmark.
    setSoundMuted(localStorage.getItem("kk-muted") === "1");
  } catch (err) {
    console.error("soundpack failed to load", err);
    app.notices.show("Soundpack failed to load — typing silently");
  }

  // Folder: from config, or the first-run scene.
  const config = await store.loadConfig();
  app.folder = config.folder;
  if (!app.folder) {
    app.folder = await firstRunScene();
    await store.saveConfig({ folder: app.folder, last_doc: null });
  }

  // Document: last one (wherever it lives), else newest in folder, else a
  // fresh untitled.
  const entries = await store.listFolder(app.folder);
  let last = entries.find((e) => e.path === config.last_doc);
  if (!last && config.last_doc) {
    const mtime = await store.statMtime(config.last_doc);
    if (mtime !== null) {
      last = {
        name: config.last_doc.split("/").pop() ?? config.last_doc,
        path: config.last_doc,
        modified_ms: mtime,
      };
    }
  }
  if (last ?? entries[0]) {
    await openFile(last ?? entries[0]);
  } else {
    const entry = await store.createDoc(app.folder);
    await openFile(entry);
  }

  // Feel-engine adapter: capture-phase keydown on the editor root.
  app.editorRoot.addEventListener(
    "keydown",
    (e: KeyboardEvent) => {
      app.engine?.resume();
      if (!app.readOnly) app.engine?.handleKeydown(e);
      // Typing melts the chrome away; command chords don't count as typing.
      if (!e.metaKey && !e.ctrlKey) app.chrome.hide();
    },
    { capture: true },
  );

  // Persistence discipline: flush on blur; reload on focus if clean.
  window.addEventListener("blur", () => void app.saver.flush());
  window.addEventListener("focus", () => void maybeReloadFromDisk());

  // File/View actions live in the native menu (File > New/Open/Save,
  // View > sidebar/focus). The menu owns their accelerators — routing the
  // emitted event here keeps one code path for menu clicks and shortcuts.
  await listen<string>("menu", (event) => {
    switch (event.payload) {
      case "new":
        void newFile();
        break;
      case "open":
        void openViaDialog();
        break;
      case "save":
        void saveNow();
        break;
      case "save_as":
        void saveAs();
        break;
      case "close":
        void closeDocument();
        break;
      case "toggle_sidebar":
        toggleSidebar();
        break;
      case "toggle_focus":
        toggleFocus();
        break;
      case "toggle_sound":
        setSoundMuted(!(app.engine?.muted ?? false));
        break;
      case "theme_system":
        setTheme("system");
        break;
      case "theme_light":
        setTheme("light");
        break;
      case "theme_dark":
        setTheme("dark");
        break;
    }
  });

  // No browser context menu on the page — KunKad is an instrument, not a
  // web view. The native menu only offers Reload / Inspect / Back, all of
  // which are noise here (Reload would drop in-flight editor state). Cut,
  // copy, and paste stay on their keyboard shortcuts.
  window.addEventListener("contextmenu", (e) => e.preventDefault());

  // Remaining debug chords not surfaced in the menu (⌘⇧…).
  window.addEventListener("keydown", async (e: KeyboardEvent) => {
    if (!e.metaKey || !e.shiftKey) return;
    if (e.code === "ArrowUp" || e.code === "ArrowDown") {
      // ⌘⇧↑ / ⌘⇧↓: master volume in 10% steps, persisted.
      if (app.engine) {
        app.engine.volume += e.code === "ArrowUp" ? 0.1 : -0.1;
        localStorage.setItem("kk-volume", String(app.engine.volume));
        app.notices.show(`♪ volume ${Math.round(app.engine.volume * 100)}%`);
      }
      e.preventDefault();
      return;
    }
    switch (e.code) {
      case "KeyL":
        app.harness.toggle();
        e.preventDefault();
        break;
      case "KeyD":
        // 10k-word gate doc — debug only, detached from autosave.
        await app.saver.flush();
        app.current = null;
        app.saver.open("", 0);
        await mountEditor(tenKWordDoc());
        renderStrip();
        e.preventDefault();
        break;
    }
  });

  renderStrip();
}

boot().catch((err) => {
  console.error("boot failed", err);
  document.body.textContent = `KunKad failed to start: ${err}`;
});
