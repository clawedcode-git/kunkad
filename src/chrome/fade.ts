import { invoke } from "@tauri-apps/api/core";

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

  private get animate(): boolean {
    return !matchMedia("(prefers-reduced-motion: reduce)").matches;
  }

  private apply(): void {
    document.body.classList.toggle("chrome-hidden", !this.visible);
    invoke("set_traffic_lights_visible", { visible: this.visible, animate: this.animate }).catch(
      () => {}, // command absent (non-mac dev) — CSS half still works
    );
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
