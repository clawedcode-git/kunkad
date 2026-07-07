/**
 * Content-preservation guard (design doc): Milkdown's AST can't round-trip
 * every markdown construct. Files carrying constructs we'd silently DROP on
 * save open read-only instead — formatting may change, content never.
 *
 * Heuristic detection, tuned to over-warn rather than eat content.
 */

export interface GuardVerdict {
  readOnly: boolean;
  /** Human-readable reasons, e.g. ["YAML front matter", "footnotes"]. */
  reasons: string[];
}

export function inspectMarkdown(markdown: string): GuardVerdict {
  const reasons: string[] = [];

  if (/^---\r?\n[\s\S]*?\r?\n---(\r?\n|$)/.test(markdown)) {
    reasons.push("YAML front matter");
  }

  // Raw HTML blocks/inline tags (comments included). Excluded from the
  // check: commonmark autolinks (<https://…>, <mail@host>) and <br> tags —
  // Milkdown's own serializer emits <br /> for empty paragraphs, and it
  // round-trips them back losslessly. The guard must accept everything our
  // own saves produce, or KunKad locks users out of their own files.
  const html = /<\/?[a-zA-Z][^>\n]*>|<!--/;
  const scrubbed = markdown
    .replace(/<(https?:[^>\s]+|[^>\s]+@[^>\s]+)>/g, "")
    .replace(/<br\s*\/?>/gi, "");
  if (html.test(scrubbed)) {
    reasons.push("raw HTML");
  }

  if (/\[\^[^\]]+\]/.test(markdown)) {
    reasons.push("footnotes");
  }

  if (/\[\[[^\]]+\]\]/.test(markdown)) {
    reasons.push("wiki-links");
  }

  return { readOnly: reasons.length > 0, reasons };
}

/** Copy for the read-only banner (exact wording from the design doc). */
export function bannerText(verdict: GuardVerdict): string {
  return `This file uses features KunKad can't safely rewrite (${verdict.reasons.join(", ")}) — opened read-only.`;
}
