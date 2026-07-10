import { Plugin, PluginKey } from "@milkdown/kit/prose/state";
import { Decoration, DecorationSet } from "@milkdown/kit/prose/view";
import type { Node as ProseNode } from "@milkdown/kit/prose/model";

/**
 * WebKit (WKWebView, so the packaged macOS app) does not blink the insertion
 * caret inside a truly empty block — it draws a static caret until the block
 * holds content. That reads as "the cursor doesn't blink on a blank page".
 *
 * When the document is just one empty paragraph we tag it `kk-empty`; a CSS
 * rule then gives that paragraph a zero-width inline box, which is enough for
 * WebKit to treat the line as non-empty and resume blinking. Invisible to the
 * writer — the page still looks blank.
 */
export const emptyCaretKey = new PluginKey("kunkad-empty-caret");

function isBlankDoc(doc: ProseNode): boolean {
  const first = doc.firstChild;
  return (
    doc.childCount === 1 &&
    first != null &&
    first.type.name === "paragraph" &&
    first.content.size === 0
  );
}

function decorate(doc: ProseNode): DecorationSet {
  if (!doc.firstChild || !isBlankDoc(doc)) return DecorationSet.empty;
  return DecorationSet.create(doc, [
    Decoration.node(0, doc.firstChild.nodeSize, { class: "kk-empty" }),
  ]);
}

export function emptyCaret(): Plugin {
  return new Plugin({
    key: emptyCaretKey,
    props: {
      decorations(state) {
        return decorate(state.doc);
      },
    },
  });
}
