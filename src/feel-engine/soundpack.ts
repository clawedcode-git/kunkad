import type { KeyKind, SampleRef, Soundpack } from "./types";

/**
 * Mechvibes-compatible soundpack parser ("single" sprite format).
 *
 * Mechvibes config.json shape:
 *   { name, key_define_type: "single", sound: "sprite.ogg",
 *     defines: { "<scancode>": [offset_ms, duration_ms] | null, ... } }
 *
 * Scancodes follow the Mechvibes convention (kbd scan codes):
 *   14 = backspace, 28 = enter, 57 = space; everything else → char pool.
 */

export class SoundpackError extends Error {}

const BACKSPACE_CODE = "14";
const RETURN_CODE = "28";
const SPACE_CODE = "57";
/** KunKad extension: optional dedicated ding slice layered on return. */
const DING_KEY = "kunkad_ding";

function kindForCode(code: string): KeyKind {
  switch (code) {
    case BACKSPACE_CODE:
      return "backspace";
    case RETURN_CODE:
      return "return";
    case SPACE_CODE:
      return "space";
    default:
      return "char";
  }
}

function parseDefine(code: string, value: unknown): SampleRef {
  if (
    !Array.isArray(value) ||
    value.length < 2 ||
    typeof value[0] !== "number" ||
    typeof value[1] !== "number"
  ) {
    throw new SoundpackError(`define "${code}" is not an [offset, duration] pair`);
  }
  const [offsetMs, durationMs] = value;
  if (offsetMs < 0) throw new SoundpackError(`define "${code}" has a negative offset`);
  if (durationMs <= 0) throw new SoundpackError(`define "${code}" has a non-positive duration`);
  return { offsetMs, durationMs };
}

function assertNoOverlap(refs: { code: string; ref: SampleRef }[]): void {
  const sorted = [...refs].sort((a, b) => a.ref.offsetMs - b.ref.offsetMs);
  for (let i = 1; i < sorted.length; i++) {
    const prev = sorted[i - 1];
    const cur = sorted[i];
    // Identical slices are fine (aliasing one sample to many keys is a
    // common Mechvibes pattern); partial overlap means broken offsets.
    const identical =
      prev.ref.offsetMs === cur.ref.offsetMs && prev.ref.durationMs === cur.ref.durationMs;
    if (!identical && prev.ref.offsetMs + prev.ref.durationMs > cur.ref.offsetMs) {
      throw new SoundpackError(
        `defines "${prev.code}" and "${cur.code}" have overlapping sprite regions`,
      );
    }
  }
}

export function parseSoundpack(configText: string): Soundpack {
  let raw: unknown;
  try {
    raw = JSON.parse(configText);
  } catch (e) {
    throw new SoundpackError(`config.json is not valid JSON: ${(e as Error).message}`);
  }
  if (typeof raw !== "object" || raw === null) {
    throw new SoundpackError("config.json must be a JSON object");
  }
  const cfg = raw as Record<string, unknown>;

  if (cfg.key_define_type !== "single") {
    throw new SoundpackError(
      `unsupported key_define_type "${String(cfg.key_define_type)}" — only "single" sprite packs are supported`,
    );
  }
  if (typeof cfg.sound !== "string" || cfg.sound.length === 0) {
    throw new SoundpackError('config.json is missing the "sound" sprite file');
  }
  if (typeof cfg.defines !== "object" || cfg.defines === null) {
    throw new SoundpackError('config.json is missing "defines"');
  }

  const pools: Record<KeyKind, SampleRef[]> = {
    char: [],
    space: [],
    return: [],
    backspace: [],
  };
  let ding: SampleRef | undefined;
  const all: { code: string; ref: SampleRef }[] = [];

  for (const [code, value] of Object.entries(cfg.defines as Record<string, unknown>)) {
    if (value === null || value === undefined) continue; // unmapped key — Mechvibes convention
    const ref = parseDefine(code, value);
    all.push({ code, ref });
    if (code === DING_KEY) {
      ding = ref;
    } else {
      pools[kindForCode(code)].push(ref);
    }
  }

  assertNoOverlap(all);

  if (pools.char.length === 0) {
    throw new SoundpackError("soundpack defines no character key samples");
  }
  // Fall back to the char pool for kinds the pack doesn't voice separately.
  for (const kind of ["space", "return", "backspace"] as KeyKind[]) {
    if (pools[kind].length === 0) pools[kind] = pools.char;
  }

  return {
    name: typeof cfg.name === "string" ? cfg.name : "unnamed pack",
    soundFile: cfg.sound,
    pools,
    ding,
  };
}
