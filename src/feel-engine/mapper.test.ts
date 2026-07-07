import { describe, expect, it } from "vitest";
import { SampleSelector } from "./mapper";
import type { Soundpack } from "./types";

const pack: Soundpack = {
  name: "t",
  soundFile: "s.wav",
  pools: {
    char: [
      { offsetMs: 0, durationMs: 100 },
      { offsetMs: 100, durationMs: 100 },
      { offsetMs: 200, durationMs: 100 },
    ],
    space: [{ offsetMs: 300, durationMs: 100 }],
    return: [{ offsetMs: 400, durationMs: 100 }],
    backspace: [{ offsetMs: 500, durationMs: 100 }],
  },
  ding: { offsetMs: 600, durationMs: 300 },
};

describe("SampleSelector", () => {
  it("never plays the same char sample twice in a row when the pool allows", () => {
    const sel = new SampleSelector(pack);
    let prev = -1;
    for (let i = 0; i < 200; i++) {
      const d = sel.pick({ kind: "char", code: "KeyA" });
      expect(d.sample.offsetMs).not.toBe(prev);
      prev = d.sample.offsetMs;
    }
  });

  it("tolerates single-sample pools (repeat unavoidable)", () => {
    const sel = new SampleSelector(pack);
    const a = sel.pick({ kind: "space", code: "Space" });
    const b = sel.pick({ kind: "space", code: "Space" });
    expect(a.sample).toEqual(b.sample);
  });

  it("keeps jitter within configured bounds", () => {
    const sel = new SampleSelector(pack, { rate: 0.04, gain: 0.15 });
    for (let i = 0; i < 500; i++) {
      const d = sel.pick({ kind: "char", code: "KeyA" });
      expect(d.rate).toBeGreaterThanOrEqual(0.96);
      expect(d.rate).toBeLessThanOrEqual(1.04);
      expect(d.gain).toBeGreaterThanOrEqual(0.85);
      expect(d.gain).toBeLessThanOrEqual(1.15);
    }
  });

  it("actually varies rate and gain (jitter is live, not constant)", () => {
    const sel = new SampleSelector(pack);
    const rates = new Set<number>();
    for (let i = 0; i < 50; i++) rates.add(sel.pick({ kind: "char", code: "KeyA" }).rate);
    expect(rates.size).toBeGreaterThan(1);
  });

  it("attaches the ding to return keystrokes only", () => {
    const sel = new SampleSelector(pack);
    expect(sel.pick({ kind: "return", code: "Enter" }).ding).toEqual(pack.ding);
    expect(sel.pick({ kind: "char", code: "KeyA" }).ding).toBeUndefined();
    expect(sel.pick({ kind: "backspace", code: "Backspace" }).ding).toBeUndefined();
  });

  it("is deterministic with an injected RNG", () => {
    const seq = [0.1, 0.5, 0.9];
    let i = 0;
    const rng = () => seq[i++ % seq.length];
    const a = new SampleSelector(pack, undefined, rng).pick({ kind: "char", code: "KeyA" });
    i = 0;
    const b = new SampleSelector(pack, undefined, rng).pick({ kind: "char", code: "KeyA" });
    expect(a).toEqual(b);
  });
});
