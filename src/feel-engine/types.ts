/**
 * FeelEngine — isolated module. Key events in, effects out.
 * No editor imports, no DOM imports outside player.ts. The engine must
 * carry unchanged to a native pivot (design doc, premise 2 fallback).
 */

export type KeyKind = "char" | "space" | "return" | "backspace";

/** A normalized, policy-approved key event. */
export interface FeelKeyEvent {
  kind: KeyKind;
  /** KeyboardEvent.code of the originating key (for per-key sample pools). */
  code: string;
}

/** A slice of the soundpack sprite. */
export interface SampleRef {
  offsetMs: number;
  durationMs: number;
}

export interface Soundpack {
  name: string;
  /** Sprite audio file, relative to the pack's directory. */
  soundFile: string;
  /** Sample pools per key kind; round-robin selects within a pool. */
  pools: Record<KeyKind, SampleRef[]>;
  /** Carriage-return ding, layered on top of the return sample. */
  ding?: SampleRef;
}

/** What the mapper decided to play for one keystroke. */
export interface PlayDecision {
  sample: SampleRef;
  /** Playback-rate jitter, multiplicative around 1.0. */
  rate: number;
  /** Gain jitter, multiplicative around 1.0. */
  gain: number;
  /** Also play the ding (return only). */
  ding?: SampleRef;
}

export interface JitterConfig {
  /** Max deviation of playbackRate from 1.0 (e.g. 0.04 → 0.96..1.04). */
  rate: number;
  /** Max deviation of gain from 1.0 (e.g. 0.15 → 0.85..1.15). */
  gain: number;
}

export const DEFAULT_JITTER: JitterConfig = { rate: 0.04, gain: 0.15 };
