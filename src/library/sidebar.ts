import type { FileEntry } from "../persistence/store";

/**
 * The folder sidebar (DESIGN.md): 232px overlay — never reflows the page —
 * plain text list, filename only, mtime order, active file marked by ink
 * weight. Empty state: one dimmed line, "Nothing yet — ⌘N".
 */
export class Sidebar {
  readonly el: HTMLElement;
  private list: HTMLElement;
  private activePath: string | null = null;

  constructor(
    parent: HTMLElement,
    private onSelect: (entry: FileEntry) => void,
  ) {
    this.el = document.createElement("nav");
    this.el.id = "sidebar";
    this.el.setAttribute("aria-label", "Drafts");
    this.list = document.createElement("ul");
    this.el.appendChild(this.list);
    parent.appendChild(this.el);
  }

  get visible(): boolean {
    return this.el.classList.contains("open");
  }

  toggle(force?: boolean): void {
    this.el.classList.toggle("open", force);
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
