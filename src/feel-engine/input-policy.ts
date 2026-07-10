import type { FeelKeyEvent } from "./types";

/**
 * Input policy (design doc): sound tracks TEXT PRODUCTION, not raw key
 * hardware. Suppress key-repeat machine-gunning, dead-key/IME composition,
 * and command chords; fire only for keydowns that produce or remove text.
 *
 * Structural subset of KeyboardEvent so the policy is testable without a DOM.
 */
export interface PolicyInput {
  key: string;
  code: string;
  repeat: boolean;
  isComposing: boolean;
  metaKey: boolean;
  ctrlKey: boolean;
  altKey?: boolean;
}

export function decide(e: PolicyInput): FeelKeyEvent | null {
  if (e.isComposing) return null; // IME composition in flight
  if (e.key === "Dead") return null; // dead key (option-e …) — no glyph yet
  if (e.metaKey || e.ctrlKey) return null; // command chords are silent

  // Held keys machine-gun, so we drop repeats — EXCEPT erasing. Holding
  // Backspace removes one character per repeat, and each removed glyph is
  // its own text event: it should click, or a held erase goes silent.
  const isErase = e.code === "Backspace" || e.code === "Delete";
  if (e.repeat && !isErase) return null;

  switch (e.code) {
    case "Space":
      return { kind: "space", code: e.code };
    case "Enter":
    case "NumpadEnter":
      return { kind: "return", code: e.code };
    case "Backspace":
    case "Delete":
      return { kind: "backspace", code: e.code };
  }

  // Printable characters (incl. option-modified glyphs like π) have a
  // single-codepoint `key`. Everything else (arrows, F-keys, modifiers,
  // Escape, Tab-as-navigation…) stays silent.
  if ([...e.key].length === 1) {
    return { kind: "char", code: e.code };
  }
  return null;
}
