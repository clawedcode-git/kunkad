import { describe, expect, it } from "vitest";
import { bannerText, inspectMarkdown } from "./guard";

describe("content-preservation guard", () => {
  it("passes ordinary markdown through as editable", () => {
    const v = inspectMarkdown("# Title\n\nSome **bold** prose with `code` and a [link](https://x.y).\n\n- a list\n\n> a quote\n");
    expect(v.readOnly).toBe(false);
    expect(v.reasons).toEqual([]);
  });

  it("flags YAML front matter", () => {
    const v = inspectMarkdown("---\ntitle: Notes\ntags: [a, b]\n---\n\nBody.\n");
    expect(v.readOnly).toBe(true);
    expect(v.reasons).toContain("YAML front matter");
  });

  it("does not mistake a thematic break mid-document for front matter", () => {
    expect(inspectMarkdown("Paragraph one.\n\n---\n\nParagraph two.\n").readOnly).toBe(false);
  });

  it("flags raw HTML blocks and comments", () => {
    expect(inspectMarkdown("Before\n\n<div class=\"x\">hi</div>\n").reasons).toContain("raw HTML");
    expect(inspectMarkdown("keep <!-- hidden note --> this\n").reasons).toContain("raw HTML");
  });

  it("does not flag commonmark autolinks as HTML", () => {
    expect(inspectMarkdown("See <https://example.com> or <mail@example.com>.\n").readOnly).toBe(false);
  });

  it("REGRESSION: accepts KunKad's own serializer output — <br /> for empty paragraphs", () => {
    // Verbatim content of a file KunKad wrote, then locked itself out of
    // (2026-07-07): Milkdown emits <br /> to preserve blank paragraphs.
    const ownOutput =
      "gffhfrtrUntitled\n\nStart writing something beautiful...\n\n<br />\n\n<br />\n\nJhjhjhkhkhjhjhjhjhj\n\n<br />\n\nKkjkj";
    expect(inspectMarkdown(ownOutput).readOnly).toBe(false);
    // All <br> spellings round-trip; other tags still flag.
    expect(inspectMarkdown("a\n\n<br>\n\n<BR/>\n\nb").readOnly).toBe(false);
    expect(inspectMarkdown("a\n\n<div>x</div>\n").readOnly).toBe(true);
  });

  it("flags footnotes and wiki-links", () => {
    expect(inspectMarkdown("A claim.[^1]\n\n[^1]: source\n").reasons).toContain("footnotes");
    expect(inspectMarkdown("Related: [[other-note]]\n").reasons).toContain("wiki-links");
  });

  it("accumulates multiple reasons into the banner copy", () => {
    const v = inspectMarkdown("---\na: 1\n---\n\nSee [[note]].\n");
    expect(v.reasons).toEqual(["YAML front matter", "wiki-links"]);
    expect(bannerText(v)).toBe(
      "This file uses features KunKad can't safely rewrite (YAML front matter, wiki-links) — opened read-only.",
    );
  });
});
