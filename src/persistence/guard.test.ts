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
