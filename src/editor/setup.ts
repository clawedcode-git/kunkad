import { Editor, defaultValueCtx, editorViewOptionsCtx, rootCtx } from "@milkdown/kit/core";
import { commonmark } from "@milkdown/kit/preset/commonmark";
import { history } from "@milkdown/kit/plugin/history";
import { listener, listenerCtx } from "@milkdown/kit/plugin/listener";

export interface EditorOptions {
  /** Fires with the full markdown on every user edit. */
  onMarkdownChange?: (markdown: string) => void;
  readOnly?: boolean;
}

/** Minimal Milkdown WYSIWYG doc — the editing surface. */
export async function createEditor(
  root: HTMLElement,
  initialMarkdown: string,
  options: EditorOptions = {},
): Promise<Editor> {
  return Editor.make()
    .config((ctx) => {
      ctx.set(rootCtx, root);
      ctx.set(defaultValueCtx, initialMarkdown);
      ctx.update(editorViewOptionsCtx, (prev) => ({
        ...prev,
        editable: () => !options.readOnly,
      }));
      if (options.onMarkdownChange) {
        const cb = options.onMarkdownChange;
        ctx.get(listenerCtx).markdownUpdated((_ctx, markdown, prev) => {
          if (markdown !== prev) cb(markdown);
        });
      }
    })
    .use(commonmark)
    .use(history)
    .use(listener)
    .create();
}
