import { Schema, type Node } from "@milkdown/kit/prose/model";
import { describe, expect, it } from "vitest";
import { resolveFocusRanges, sameRanges } from "./focus-unit";

// Minimal schema mirroring the milkdown commonmark node names.
const schema = new Schema({
  nodes: {
    doc: { content: "block+" },
    paragraph: { group: "block", content: "inline*" },
    heading: { group: "block", content: "inline*", attrs: { level: { default: 1 } } },
    blockquote: { group: "block", content: "block+" },
    code_block: { group: "block", content: "text*", marks: "" },
    bullet_list: { group: "block", content: "list_item+" },
    list_item: { content: "block+" },
    text: { group: "inline" },
  },
});

const p = (text: string) => schema.node("paragraph", null, text ? [schema.text(text)] : []);
const h = (text: string) => schema.node("heading", null, [schema.text(text)]);
const quote = (...blocks: Node[]) => schema.node("blockquote", null, blocks);
const code = (text: string) => schema.node("code_block", null, [schema.text(text)]);
const li = (...blocks: Node[]) => schema.node("list_item", null, blocks);
const ul = (...items: Node[]) => schema.node("bullet_list", null, items);
const doc = (...blocks: Node[]) => schema.node("doc", null, blocks);

/** Resolve at the position of the first occurrence of `needle`. */
function rangesAt(d: Node, needle: string) {
  let found = -1;
  d.descendants((node, pos) => {
    if (found === -1 && node.isText && node.text!.includes(needle)) {
      found = pos + node.text!.indexOf(needle) + 1;
    }
  });
  if (found === -1) throw new Error(`"${needle}" not in doc`);
  return resolveFocusRanges(d.resolve(found), d);
}

/** The focus unit's text content, for readable assertions. */
function focusText(d: Node, needle: string): string {
  return rangesAt(d, needle)
    .map((r) => d.textBetween(r.from, r.to, " "))
    .join(" | ");
}

describe("resolveFocusRanges", () => {
  it("prose: the paragraph containing the caret", () => {
    const d = doc(p("first paragraph"), p("second paragraph"), p("third"));
    expect(focusText(d, "second")).toBe("second paragraph");
  });

  it("lists: the single list item, not the whole list", () => {
    const d = doc(ul(li(p("item one")), li(p("item two")), li(p("item three"))));
    expect(focusText(d, "item two")).toBe("item two");
  });

  it("nested lists: the deepest item containing the caret", () => {
    const d = doc(ul(li(p("outer"), ul(li(p("inner one")), li(p("inner two"))))));
    expect(focusText(d, "inner two")).toBe("inner two");
  });

  it("blockquotes: one paragraph within the quote", () => {
    const d = doc(quote(p("quote line one"), p("quote line two")), p("after"));
    expect(focusText(d, "line two")).toBe("quote line two");
  });

  it("code: the whole fence, never half a block", () => {
    const d = doc(p("before"), code("line1\nline2\nline3"), p("after"));
    expect(focusText(d, "line2")).toBe("line1\nline2\nline3");
  });

  it("headings stay lit with the block that follows", () => {
    const d = doc(h("Section title"), p("opening line"), p("later"));
    expect(focusText(d, "Section")).toBe("Section title | opening line");
  });

  it("a heading at document end pairs with nothing", () => {
    const d = doc(p("body"), h("Trailing heading"));
    expect(focusText(d, "Trailing")).toBe("Trailing heading");
  });

  it("sameRanges detects unchanged units (decoration recompute gate)", () => {
    const d = doc(p("alpha beta gamma"), p("delta"));
    const a = rangesAt(d, "alpha");
    const b = rangesAt(d, "gamma"); // same paragraph, different caret
    expect(sameRanges(a, b)).toBe(true);
    const c = rangesAt(d, "delta"); // different paragraph
    expect(sameRanges(a, c)).toBe(false);
  });
});
