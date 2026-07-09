import type { FileEntry } from "../persistence/store";

/**
 * The folder sidebar (DESIGN.md): 232px overlay — never reflows the page —
 * plain text list, filename only, mtime order, active file marked by ink
 * weight. Empty state: one dimmed line, "Nothing yet — ⌘N".
 *
 * A visible toggle icon sits top-left (right of the traffic lights). It
 * shows/hides the sidebar and the sidebar STAYS in that state — no auto-
 * hide. ⌘\ and the View menu drive the same toggle. The icon fades with
 * the rest of the chrome while typing and returns on mouse move.
 */
export class Sidebar {
  readonly el: HTMLElement;
  readonly toggleBtn: HTMLElement;
  private list: HTMLElement;
  private activePath: string | null = null;
  private open = false;

  constructor(
    parent: HTMLElement,
    private onSelect: (entry: FileEntry) => void,
  ) {
    this.el = document.createElement("nav");
    this.el.id = "sidebar";
    this.el.setAttribute("aria-label", "Drafts");
    this.list = document.createElement("ul");
    this.el.appendChild(this.list);

    this.toggleBtn = document.createElement("button");
    this.toggleBtn.id = "sidebar-toggle";
    this.toggleBtn.setAttribute("aria-label", "Toggle sidebar");
    this.toggleBtn.title = "Toggle sidebar (⌘\\)";
    // Sidebar glyph: panel outline with a divider for the rail.
    this.toggleBtn.innerHTML =
      `<svg viewBox="0 0 24 24" width="17" height="17" fill="none" ` +
      `stroke="currentColor" stroke-width="1.6" stroke-linecap="round" ` +
      `stroke-linejoin="round"><rect x="3" y="4.5" width="18" height="15" rx="2.5"/>` +
      `<line x1="9.5" y1="4.5" x2="9.5" y2="19.5"/></svg>`;
    this.toggleBtn.addEventListener("click", () => this.toggle());

    parent.append(this.toggleBtn, this.el);
    this.apply();
  }

  private apply(): void {
    this.el.classList.toggle("open", this.open);
    this.toggleBtn.classList.toggle("active", this.open);
    // Shift the page so an open sidebar never covers the text.
    document.body.classList.toggle("sidebar-open", this.open);
  }

  get visible(): boolean {
    return this.open;
  }

  /** ⌘\ / View menu / toggle icon. Stays where set — no auto-hide. */
  toggle(force?: boolean): void {
    this.open = force ?? !this.open;
    this.apply();
  }

  setActive(path: string | null): void {
    this.activePath = path;
    for (const li of this.list.querySelectorAll("li")) {
      li.classList.toggle("active", li.dataset.path === path);
    }
  }

  render(entries: FileEntry[]): void {
    this.list.replaceChildren();
    if (entries.length === 0) {
      const empty = document.createElement("li");
      empty.className = "empty";
      empty.textContent = "Nothing yet — ⌘N";
      this.list.appendChild(empty);
      return;
    }
    for (const entry of entries) {
      const li = document.createElement("li");
      li.textContent = entry.name;
      li.dataset.path = entry.path;
      li.classList.toggle("active", entry.path === this.activePath);
      li.addEventListener("click", () => this.onSelect(entry));
      this.list.appendChild(li);
    }
  }
}
