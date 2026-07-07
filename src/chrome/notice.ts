/**
 * Strip notices (design doc): the strip's one exception to invisibility.
 * Auto-reveal with the notice, hold ~5s, fade; the text persists in the
 * notice slot until click-dismissed. Never modal, never blocks typing.
 */
export class NoticeArea {
  private el: HTMLElement;
  private hideTimer: ReturnType<typeof setTimeout> | null = null;
  /** Notices must reach the user even when the chrome is hidden. */
  onReveal?: () => void;

  constructor(parent: HTMLElement) {
    this.el = document.createElement("button");
    this.el.id = "notice";
    this.el.title = "Dismiss";
    this.el.addEventListener("click", () => this.dismiss());
    parent.prepend(this.el);
  }

  show(text: string): void {
    this.el.textContent = text;
    this.el.classList.add("visible");
    this.onReveal?.();
    if (this.hideTimer) clearTimeout(this.hideTimer);
    // The reveal fades after 5s; the text stays for the next hover.
    this.hideTimer = setTimeout(() => this.el.classList.remove("visible"), 5000);
  }

  dismiss(): void {
    if (this.hideTimer) clearTimeout(this.hideTimer);
    this.el.textContent = "";
    this.el.classList.remove("visible");
  }
}
