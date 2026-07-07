import { Editor, defaultValueCtx, rootCtx } from "@milkdown/kit/core";
import { commonmark } from "@milkdown/kit/preset/commonmark";
import { history } from "@milkdown/kit/plugin/history";

/** Minimal Milkdown WYSIWYG doc — the spike's editing surface. */
export async function createEditor(root: HTMLElement, initialMarkdown: string): Promise<Editor> {
  return Editor.make()
    .config((ctx) => {
      ctx.set(rootCtx, root);
      ctx.set(defaultValueCtx, initialMarkdown);
    })
    .use(commonmark)
    .use(history)
    .create();
}
