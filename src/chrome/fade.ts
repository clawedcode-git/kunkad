/**
 * Chrome fade choreography (design doc): chrome fades OUT on the first
 * keystroke (~200ms ease-out), IN on any mouse move — never region-hover —
 * and never fades while the pointer is over the sidebar. The traffic
 * lights fade natively on the same beat. Reduce Motion → instant.
 */
export class ChromeFade {
  private visible = true;
  private overSidebar = false;

  constructor(sidebarEl: HTMLElement) {
    sidebarEl.addEventListener("mouseenter", () => (this.overSidebar = true));
    sidebarEl.addEventListener("mouseleave", () => (this.overSidebar = false));
    document.addEventListener("mousemove", () => this.show());
  }

  private apply(): void {
    document.body.classList.toggle("chrome-hidden", !this.visible);
    // The traffic lights live in the native title bar now, so we leave them
    // be — only the page-drawn chrome (strip, toggle) fades on the keystroke.
  }

  hide(): void {
    if (!this.visible || this.overSidebar) return;
    this.visible = false;
    this.apply();
  }

  show(): void {
    if (this.visible) return;
    this.visible = true;
    this.apply();
  }
}
