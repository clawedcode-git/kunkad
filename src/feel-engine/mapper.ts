import type { FeelKeyEvent, JitterConfig, PlayDecision, Soundpack } from "./types";
import { DEFAULT_JITTER } from "./types";

/**
 * Picks which sample to play for a keystroke: round-robin-ish selection
 * that never repeats the same sample twice in a row (when the pool allows),
 * plus bounded pitch/volume jitter so fast typing sounds like a machine,
 * not a looped mp3.
 */
export class SampleSelector {
  private lastIndex: Partial<Record<FeelKeyEvent["kind"], number>> = {};

  constructor(
    private pack: Soundpack,
    private jitter: JitterConfig = DEFAULT_JITTER,
    /** Injectable RNG for deterministic tests. */
    private random: () => number = Math.random,
  ) {}

  pick(event: FeelKeyEvent): PlayDecision {
    const pool = this.pack.pools[event.kind];
    let index = Math.floor(this.random() * pool.length);
    if (pool.length > 1 && index === this.lastIndex[event.kind]) {
      index = (index + 1) % pool.length;
    }
    this.lastIndex[event.kind] = index;

    const spread = (max: number) => 1 + (this.random() * 2 - 1) * max;
    return {
      sample: pool[index],
      rate: spread(this.jitter.rate),
      gain: spread(this.jitter.gain),
      ding: event.kind === "return" ? this.pack.ding : undefined,
    };
  }
}
