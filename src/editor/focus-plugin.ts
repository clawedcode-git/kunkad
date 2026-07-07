import { Plugin, PluginKey } from "@milkdown/kit/prose/state";
import { Decoration, DecorationSet } from "@milkdown/kit/prose/view";
import { resolveFocusRanges, sameRanges, type FocusRange } from "./focus-unit";

/**
 * Focus mode (design doc): dim every block except the active focus unit.
 * Decorations recompute ONLY when the unit changes — never per keystroke
 * inside the same block (performance issue 5). The dim itself is a CSS
 * class swap; the 200ms ease lives in tokens.css.
 */

export const focusKey = new PluginKey<FocusState>("kunkad-focus");

interface FocusState {
  enabled: boolean;
  ranges: FocusRange[];
  decorations: DecorationSet;
}

function decorate(ranges: FocusRange[], doc: Parameters<typeof DecorationSet.create>[0]): DecorationSet {
  return DecorationSet.create(
    doc,
    ranges.map((r) => Decoration.node(r.from, r.to, { class: "kk-active" })),
  );
}

export function focusPlugin(): Plugin<FocusState> {
  return new Plugin<FocusState>({
    key: focusKey,
    state: {
      init: () => ({ enabled: false, ranges: [], decorations: DecorationSet.empty }),
      apply(tr, prev) {
        const toggle = tr.getMeta(focusKey) as boolean | undefined;
        const enabled = toggle ?? prev.enabled;
        if (!enabled) {
          return prev.enabled === enabled && prev.ranges.length === 0
            ? prev
            : { enabled, ranges: [], decorations: DecorationSet.empty };
        }
        const ranges = resolveFocusRanges(tr.selection.$head, tr.doc);
        // Same unit and nothing structural changed → keep (mapped) decorations.
        if (prev.enabled && !tr.docChanged && sameRanges(ranges, prev.ranges)) {
          return prev;
        }
        if (prev.enabled && tr.docChanged && sameRanges(ranges, prev.ranges)) {
          return { enabled, ranges, decorations: prev.decorations.map(tr.mapping, tr.doc) };
        }
        return { enabled, ranges, decorations: decorate(ranges, tr.doc) };
      },
    },
    props: {
      decorations(state) {
        return focusKey.getState(state)?.decorations;
      },
    },
  });
}
