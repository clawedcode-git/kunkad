import { describe, expect, it } from "vitest";
import { decide, type PolicyInput } from "./input-policy";

function key(overrides: Partial<PolicyInput>): PolicyInput {
  return {
    key: "a",
    code: "KeyA",
    repeat: false,
    isComposing: false,
    metaKey: false,
    ctrlKey: false,
    ...overrides,
  };
}

describe("input policy", () => {
  it("maps printable characters to char", () => {
    expect(decide(key({}))).toEqual({ kind: "char", code: "KeyA" });
    expect(decide(key({ key: "É", code: "KeyE" }))?.kind).toBe("char");
    expect(decide(key({ key: "π", code: "KeyP", altKey: true }))?.kind).toBe("char");
  });

  it("maps space, return, and backspace to their voices", () => {
    expect(decide(key({ key: " ", code: "Space" }))?.kind).toBe("space");
    expect(decide(key({ key: "Enter", code: "Enter" }))?.kind).toBe("return");
    expect(decide(key({ key: "Enter", code: "NumpadEnter" }))?.kind).toBe("return");
    expect(decide(key({ key: "Backspace", code: "Backspace" }))?.kind).toBe("backspace");
    expect(decide(key({ key: "Delete", code: "Delete" }))?.kind).toBe("backspace");
  });

  it("suppresses key repeat for typing (held char keys don't machine-gun)", () => {
    expect(decide(key({ repeat: true }))).toBeNull();
    expect(decide(key({ key: " ", code: "Space", repeat: true }))).toBeNull();
  });

  it("still clicks on held erase (each removed character sounds)", () => {
    expect(decide(key({ key: "Backspace", code: "Backspace", repeat: true }))?.kind).toBe(
      "backspace",
    );
    expect(decide(key({ key: "Delete", code: "Delete", repeat: true }))?.kind).toBe("backspace");
  });

  it("suppresses IME composition and dead keys", () => {
    expect(decide(key({ isComposing: true }))).toBeNull();
    expect(decide(key({ key: "Dead", code: "KeyE" }))).toBeNull();
  });

  it("suppresses command chords", () => {
    expect(decide(key({ metaKey: true, key: "s", code: "KeyS" }))).toBeNull();
    expect(decide(key({ ctrlKey: true, key: "a", code: "KeyA" }))).toBeNull();
  });

  it("stays silent on non-printing keys", () => {
    for (const [k, c] of [
      ["Shift", "ShiftLeft"],
      ["Meta", "MetaLeft"],
      ["ArrowLeft", "ArrowLeft"],
      ["Escape", "Escape"],
      ["F5", "F5"],
      ["Tab", "Tab"],
    ]) {
      expect(decide(key({ key: k, code: c }))).toBeNull();
    }
  });
});
