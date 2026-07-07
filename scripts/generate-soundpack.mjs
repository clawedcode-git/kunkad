// Synthesizes the "olympia" typewriter soundpack: a single WAV sprite +
// Mechvibes-format config.json. This is the offline placeholder voice —
// any real Mechvibes "single" pack drops into public/soundpacks/ unchanged.
//
// Sprite layout: [char x4 variants][space][backspace][return][ding],
// 60ms silence between slices so playback never bleeds.

import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const SR = 44100;
const OUT_DIR = join(dirname(fileURLToPath(import.meta.url)), "..", "public", "soundpacks", "olympia");

const rng = (() => {
  let s = 0x6b756e6b; // deterministic: same pack every run
  return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 0xffffffff);
})();

/** Decaying filtered noise burst + a low "thock" — one key strike. */
function strike({ ms, noiseHz, thumpHz, thumpAmt, decay, amp }) {
  const n = Math.floor((ms / 1000) * SR);
  const out = new Float64Array(n);
  let lp = 0;
  const alpha = Math.min(1, noiseHz / SR) * 2 * Math.PI;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const env = Math.exp(-t * decay);
    lp += alpha * ((rng() * 2 - 1) - lp); // one-pole lowpass on white noise
    const click = lp * env;
    const thump = Math.sin(2 * Math.PI * thumpHz * t) * Math.exp(-t * decay * 1.6) * thumpAmt;
    out[i] = (click + thump) * amp;
  }
  // 2ms attack ramp kills the DC pop at slice start.
  const attack = Math.floor(SR * 0.002);
  for (let i = 0; i < attack && i < n; i++) out[i] *= i / attack;
  return out;
}

/** The carriage-return bell: two detuned decaying sines. */
function ding({ ms = 450, hz = 1245, amp = 0.5 }) {
  const n = Math.floor((ms / 1000) * SR);
  const out = new Float64Array(n);
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const env = Math.exp(-t * 7);
    out[i] = (Math.sin(2 * Math.PI * hz * t) + 0.4 * Math.sin(2 * Math.PI * hz * 2.76 * t)) * env * amp * 0.7;
  }
  const attack = Math.floor(SR * 0.001);
  for (let i = 0; i < attack && i < n; i++) out[i] *= i / attack;
  return out;
}

const GAP_MS = 60;
const slices = [
  // Four char variants: slightly different tone/decay so round-robin breathes.
  ["char1", strike({ ms: 90, noiseHz: 3400, thumpHz: 170, thumpAmt: 0.35, decay: 52, amp: 0.75 })],
  ["char2", strike({ ms: 90, noiseHz: 3000, thumpHz: 155, thumpAmt: 0.4, decay: 58, amp: 0.72 })],
  ["char3", strike({ ms: 90, noiseHz: 3800, thumpHz: 185, thumpAmt: 0.3, decay: 48, amp: 0.78 })],
  ["char4", strike({ ms: 90, noiseHz: 3200, thumpHz: 165, thumpAmt: 0.38, decay: 55, amp: 0.7 })],
  ["space", strike({ ms: 110, noiseHz: 1400, thumpHz: 105, thumpAmt: 0.7, decay: 40, amp: 0.8 })],
  ["backspace", strike({ ms: 100, noiseHz: 2000, thumpHz: 130, thumpAmt: 0.55, decay: 45, amp: 0.75 })],
  ["return", strike({ ms: 140, noiseHz: 1700, thumpHz: 95, thumpAmt: 0.8, decay: 34, amp: 0.85 })],
  ["ding", ding({})],
];

// Concatenate with gaps; track offsets.
const gap = Math.floor((GAP_MS / 1000) * SR);
const total = slices.reduce((acc, [, s]) => acc + s.length + gap, 0);
const sprite = new Float64Array(total);
const offsets = {};
let cursor = 0;
for (const [name, s] of slices) {
  sprite.set(s, cursor);
  offsets[name] = { offsetMs: Math.round((cursor / SR) * 1000), durationMs: Math.round((s.length / SR) * 1000) };
  cursor += s.length + gap;
}

// 16-bit PCM mono WAV.
function wav(samples) {
  const data = Buffer.alloc(samples.length * 2);
  for (let i = 0; i < samples.length; i++) {
    data.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(samples[i] * 32767))), i * 2);
  }
  const header = Buffer.alloc(44);
  header.write("RIFF", 0);
  header.writeUInt32LE(36 + data.length, 4);
  header.write("WAVE", 8);
  header.write("fmt ", 12);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20); // PCM
  header.writeUInt16LE(1, 22); // mono
  header.writeUInt32LE(SR, 24);
  header.writeUInt32LE(SR * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write("data", 36);
  header.writeUInt32LE(data.length, 40);
  return Buffer.concat([header, data]);
}

// Mechvibes "single" config: char variants aliased across the full main
// block of kbd scancodes — letters, digits, punctuation, tab — so every
// text-producing key has a voice (step 4: per-key mapping completeness).
// Specials keep their canonical codes (14 backspace, 28 enter, 57 space).
const def = (name) => [offsets[name].offsetMs, offsets[name].durationMs];
const CHAR_CODES = [
  // digits row: 1..0 - =
  2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13,
  // tab + qwerty row + [ ] \
  15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 43,
  // home row + ; ' `
  30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41,
  // bottom row + , . /
  44, 45, 46, 47, 48, 49, 50, 51, 52, 53,
];
const defines = {
  14: def("backspace"),
  28: def("return"),
  57: def("space"),
  kunkad_ding: def("ding"),
};
CHAR_CODES.forEach((code, i) => {
  defines[code] = def(`char${(i % 4) + 1}`);
});

mkdirSync(OUT_DIR, { recursive: true });
writeFileSync(join(OUT_DIR, "sprite.wav"), wav(sprite));
writeFileSync(
  join(OUT_DIR, "config.json"),
  JSON.stringify(
    { name: "olympia", key_define_type: "single", sound: "sprite.wav", defines },
    null,
    2,
  ),
);
console.log(`olympia pack written to ${OUT_DIR} (${(total / SR).toFixed(2)}s sprite, ${Object.keys(defines).length} defines)`);
