import type { FileEntry } from "../persistence/store";

/**
 * The folder sidebar (DESIGN.md): 232px overlay — never reflows the page —
 * plain text list, filename only, mtime order, active file marked by ink
 * weight. Empty state: one dimmed line, "Nothing yet — ⌘N".
 *
 * Two ways in, so it's discoverable without cluttering the page:
 *  - PEEK: a faint handle at the window's left edge; hovering it slides the
 *    sidebar in, moving away slides it back out.
 *  - PIN: ⌘\ (or the View menu, or clicking the handle) keeps it open for
 *    deliberate browsing until toggled off.
 * Visible = pinned OR peeking.
 */
export class Sidebar {
  readonly el: HTMLElement;
  private edge: HTMLElement;
  private list: HTMLElement;
  private activePath: string | null = null;
  private pinned = false;
  private peeking = false;

  constructor(
    parent: HTMLElement,
    private onSelect: (entry: FileEntry) => void,
  ) {
    this.el = document.createElement("nav");
    this.el.id = "sidebar";
    this.el.setAttribute("aria-label", "Drafts");
    this.list = document.createElement("ul");
    this.el.appendChild(this.list);

    // Left-edge handle: always present so the sidebar is never truly lost.
    this.edge = document.createElement("button");
    this.edge.id = "sidebar-edge";
    this.edge.setAttribute("aria-label", "Show drafts");
    this.edge.addEventListener("mouseenter", () => this.setPeek(true));
    this.edge.addEventListener("click", () => this.toggle()); // click = pin
    // Leaving the sidebar retracts a peek (a pin stays put).
    this.el.addEventListener("mouseleave", () => this.setPeek(false));

    parent.append(this.edge, this.el);
    this.apply();
  }

  private apply(): void {
    this.el.classList.toggle("open", this.pinned || this.peeking);
    this.edge.classList.toggle("hidden", this.pinned || this.peeking);
  }

  private setPeek(on: boolean): void {
    if (this.pinned) return; // pinned sidebar ignores hover
    this.peeking = on;
    this.apply();
  }

  get visible(): boolean {
    return this.pinned || this.peeking;
  }

  /** ⌘\ / View menu / edge click: pin toggle. */
  toggle(force?: boolean): void {
    this.pinned = force ?? !this.pinned;
    this.peeking = false;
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
      li.addEventListener("click", () => {
        this.onSelect(entry);
        this.setPeek(false); // picking a file from a peek retracts it
      });
      this.list.appendChild(li);
    }
  }
}
