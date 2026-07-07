import type { PlayDecision, SampleRef } from "./types";

/**
 * WebAudio sprite player. All samples live in one pre-decoded AudioBuffer;
 * each keystroke spawns a throwaway AudioBufferSourceNode (they're designed
 * to be recreated per playback). latencyHint "interactive" asks macOS for
 * the small output buffer.
 */
export class SpritePlayer {
  private master: GainNode;

  private constructor(
    private ctx: AudioContext,
    private buffer: AudioBuffer,
  ) {
    this.master = ctx.createGain();
    this.master.connect(ctx.destination);
  }

  static async load(spriteUrl: string): Promise<SpritePlayer> {
    const ctx = new AudioContext({ latencyHint: "interactive" });
    const res = await fetch(spriteUrl);
    if (!res.ok) throw new Error(`soundpack sprite fetch failed: ${res.status} ${spriteUrl}`);
    const bytes = await res.arrayBuffer();
    const buffer = await ctx.decodeAudioData(bytes);
    return new SpritePlayer(ctx, buffer);
  }

  /** Master volume 0..1 (step 4: volume control). */
  set volume(v: number) {
    // setTargetAtTime avoids zipper clicks on rapid adjustment.
    this.master.gain.setTargetAtTime(Math.max(0, Math.min(1, v)), this.ctx.currentTime, 0.01);
  }

  /** Browsers start AudioContexts suspended; resume on first user gesture. */
  async resume(): Promise<void> {
    if (this.ctx.state === "suspended") await this.ctx.resume();
  }

  /**
   * Output latency the harness must add to software-side timings —
   * keydown→source.start() is NOT sound-at-speaker (eng review, outside
   * voice #3). baseLatency is the processing quantum; outputLatency the
   * device buffer.
   */
  get outputLatencyMs(): number {
    const out = (this.ctx.outputLatency ?? 0) + (this.ctx.baseLatency ?? 0);
    return out * 1000;
  }

  private playSlice(sample: SampleRef, rate: number, gainValue: number): void {
    const source = this.ctx.createBufferSource();
    source.buffer = this.buffer;
    source.playbackRate.value = rate;
    const gain = this.ctx.createGain();
    gain.gain.value = gainValue;
    source.connect(gain).connect(this.master);
    source.start(0, sample.offsetMs / 1000, sample.durationMs / 1000);
  }

  /** Returns performance.now() at the moment playback was scheduled. */
  play(decision: PlayDecision): number {
    this.playSlice(decision.sample, decision.rate, decision.gain);
    if (decision.ding) this.playSlice(decision.ding, 1, 0.9);
    return performance.now();
  }
}
