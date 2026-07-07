import { Plugin, PluginKey } from "@milkdown/kit/prose/state";
import type { EditorView } from "@milkdown/kit/prose/view";

/**
 * Typewriter scroll (design doc): the caret line stays vertically centered
 * while typing. rAF-batched with a ~120ms settle; Reduce Motion collapses
 * to an instant jump. Centers on document edits (typing), not on clicks —
 * clicking around a document shouldn't yank the page.
 */

export const typewriterKey = new PluginKey("kunkad-typewriter");

const SETTLE_MS = 120;

const reducedMotion = () =>
  typeof matchMedia !== "undefined" && matchMedia("(prefers-reduced-motion: reduce)").matches;

export function typewriterScroll(scroller: HTMLElement): Plugin {
  let raf = 0;
  let animFrom = 0;
  let animTo = 0;
  let animStart = 0;

  function animate(now: number): void {
    const t = Math.min(1, (now - animStart) / SETTLE_MS);
    const ease = 1 - (1 - t) * (1 - t); // ease-out
    scroller.scrollTop = animFrom + (animTo - animFrom) * ease;
    raf = t < 1 ? requestAnimationFrame(animate) : 0;
  }

  function center(view: EditorView): void {
    const head = view.state.selection.head;
    const coords = view.coordsAtPos(head);
    const box = scroller.getBoundingClientRect();
    const target =
      scroller.scrollTop + (coords.top + coords.bottom) / 2 - (box.top + box.height / 2);
    if (Math.abs(target - scroller.scrollTop) < 4) return; // already centered
    if (reducedMotion()) {
      scroller.scrollTop = target;
      return;
    }
    animFrom = scroller.scrollTop;
    animTo = target;
    animStart = performance.now();
    if (!raf) raf = requestAnimationFrame(animate);
  }

  return new Plugin({
    key: typewriterKey,
    view: () => ({
      update(view, prevState) {
        // Only when the document changed (typing), and batched to a frame.
        if (view.state.doc.eq(prevState.doc)) return;
        requestAnimationFrame(() => center(view));
      },
      destroy() {
        if (raf) cancelAnimationFrame(raf);
      },
    }),
  });
}
