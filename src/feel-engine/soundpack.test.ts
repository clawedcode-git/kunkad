import { describe, expect, it } from "vitest";
import { SoundpackError, parseSoundpack } from "./soundpack";

const validConfig = JSON.stringify({
  name: "test pack",
  key_define_type: "single",
  sound: "sprite.wav",
  defines: {
    "30": [0, 100], // 'a' → char pool
    "31": [100, 100], // 's' → char pool
    "57": [200, 120], // space
    "28": [320, 200], // return
    "14": [520, 150], // backspace
    kunkad_ding: [670, 400],
    "99": null, // unmapped key — must be tolerated
  },
});

describe("parseSoundpack", () => {
  it("parses a valid single-sprite pack into kind pools", () => {
    const pack = parseSoundpack(validConfig);
    expect(pack.name).toBe("test pack");
    expect(pack.soundFile).toBe("sprite.wav");
    expect(pack.pools.char).toHaveLength(2);
    expect(pack.pools.space).toEqual([{ offsetMs: 200, durationMs: 120 }]);
    expect(pack.pools.return).toEqual([{ offsetMs: 320, durationMs: 200 }]);
    expect(pack.pools.backspace).toEqual([{ offsetMs: 520, durationMs: 150 }]);
    expect(pack.ding).toEqual({ offsetMs: 670, durationMs: 400 });
  });

  it("falls back to the char pool for unvoiced kinds", () => {
    const pack = parseSoundpack(
      JSON.stringify({
        name: "chars only",
        key_define_type: "single",
        sound: "s.wav",
        defines: { "30": [0, 100] },
      }),
    );
    expect(pack.pools.space).toEqual(pack.pools.char);
    expect(pack.pools.return).toEqual(pack.pools.char);
    expect(pack.pools.backspace).toEqual(pack.pools.char);
  });

  it("rejects malformed JSON with a clear error", () => {
    expect(() => parseSoundpack("{ not json")).toThrowError(SoundpackError);
    expect(() => parseSoundpack("{ not json")).toThrowError(/not valid JSON/);
  });

  it("rejects a missing sound file field", () => {
    expect(() =>
      parseSoundpack(JSON.stringify({ key_define_type: "single", defines: { "30": [0, 1] } })),
    ).toThrowError(/missing the "sound"/);
  });

  it("rejects multi packs (unsupported)", () => {
    expect(() =>
      parseSoundpack(JSON.stringify({ key_define_type: "multi", sound: "x", defines: {} })),
    ).toThrowError(/unsupported key_define_type/);
  });

  it("rejects negative offsets and non-positive durations", () => {
    const base = { key_define_type: "single", sound: "s.wav" };
    expect(() =>
      parseSoundpack(JSON.stringify({ ...base, defines: { "30": [-5, 100] } })),
    ).toThrowError(/negative offset/);
    expect(() =>
      parseSoundpack(JSON.stringify({ ...base, defines: { "30": [0, 0] } })),
    ).toThrowError(/non-positive duration/);
  });

  it("rejects partially overlapping sprite regions", () => {
    expect(() =>
      parseSoundpack(
        JSON.stringify({
          key_define_type: "single",
          sound: "s.wav",
          defines: { "30": [0, 150], "31": [100, 100] },
        }),
      ),
    ).toThrowError(/overlapping/);
  });

  it("allows identical (aliased) regions on different keys", () => {
    const pack = parseSoundpack(
      JSON.stringify({
        key_define_type: "single",
        sound: "s.wav",
        defines: { "30": [0, 100], "31": [0, 100] },
      }),
    );
    expect(pack.pools.char).toHaveLength(2);
  });

  it("rejects a pack with no character samples", () => {
    expect(() =>
      parseSoundpack(
        JSON.stringify({
          key_define_type: "single",
          sound: "s.wav",
          defines: { "57": [0, 100] },
        }),
      ),
    ).toThrowError(/no character key samples/);
  });
});
