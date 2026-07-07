import type { Node, ResolvedPos } from "@milkdown/kit/prose/model";

/**
 * Focus unit (design doc): the smallest block that contains the caret —
 * a paragraph in prose, a single list item in lists, one paragraph within
 * blockquotes, the whole fence for code. Headings stay lit together with
 * the first block that follows them.
 *
 * Returns the node range(s) to keep at full ink; everything else dims.
 */

export interface FocusRange {
  from: number;
  to: number;
}

const CODE = new Set(["code_block", "codeBlock", "fence"]);
const LIST_ITEM = new Set(["list_item", "listItem", "task_list_item", "taskListItem"]);
const QUOTE = new Set(["blockquote"]);
const HEADING = new Set(["heading"]);

function nodeRange($pos: ResolvedPos, depth: number): FocusRange {
  return { from: $pos.before(depth), to: $pos.after(depth) };
}

export function resolveFocusRanges($pos: ResolvedPos, doc: Node): FocusRange[] {
  // Whole fence: dimming half a code block reads as broken.
  for (let d = $pos.depth; d >= 1; d--) {
    if (CODE.has($pos.node(d).type.name)) return [nodeRange($pos, d)];
  }

  // Deepest list item: "the thing I'm working on" in a list is the item.
  for (let d = $pos.depth; d >= 1; d--) {
    if (LIST_ITEM.has($pos.node(d).type.name)) return [nodeRange($pos, d)];
  }

  // Inside a blockquote: the paragraph within, not the whole quote.
  for (let d = $pos.depth; d >= 1; d--) {
    if (QUOTE.has($pos.node(d).type.name)) {
      const childDepth = Math.min(d + 1, $pos.depth);
      return [nodeRange($pos, childDepth)];
    }
  }

  // Prose: the top-level block (paragraph, heading, …).
  if ($pos.depth < 1) return [];
  const unit = nodeRange($pos, 1);
  const node = $pos.node(1);

  // Heading pairing: a section title never dims away from its opening line.
  if (HEADING.has(node.type.name)) {
    const index = $pos.index(0);
    if (index + 1 < doc.childCount) {
      const next = doc.child(index + 1);
      return [unit, { from: unit.to, to: unit.to + next.nodeSize }];
    }
  }
  return [unit];
}

export function sameRanges(a: FocusRange[], b: FocusRange[]): boolean {
  return a.length === b.length && a.every((r, i) => r.from === b[i].from && r.to === b[i].to);
}
