import { decide, type PolicyInput } from "./input-policy";
import { SampleSelector } from "./mapper";
import { SpritePlayer } from "./player";
import { parseSoundpack } from "./soundpack";
import type { FeelKeyEvent } from "./types";

export interface KeystrokeTiming {
  event: FeelKeyEvent;
  /** performance.now() of the keydown event (event.timeStamp). */
  keydownAt: number;
  /** performance.now() when playback was scheduled. */
  scheduledAt: number;
  /** AudioContext output+base latency in ms — add for sound-at-speaker. */
  outputLatencyMs: number;
}

/**
 * FeelEngine facade: policy → selector → player. The host (ProseMirror
 * adapter, or a future native shell) feeds it keydowns; the engine owns
 * everything sonic. `onKeystroke` is the latency harness hook.
 */
export class FeelEngine {
  muted = false;
  private volumeLevel = 1;

  private constructor(
    private player: SpritePlayer,
    private selector: SampleSelector,
    public readonly packName: string,
    public onKeystroke?: (t: KeystrokeTiming) => void,
  ) {}

  static async load(packDir: string): Promise<FeelEngine> {
    const res = await fetch(`${packDir}/config.json`);
    if (!res.ok) throw new Error(`soundpack config fetch failed: ${res.status}`);
    const pack = parseSoundpack(await res.text());
    const player = await SpritePlayer.load(`${packDir}/${pack.soundFile}`);
    return new FeelEngine(player, new SampleSelector(pack), pack.name);
  }

  async resume(): Promise<void> {
    await this.player.resume();
  }

  /** Master volume 0..1, clamped. */
  get volume(): number {
    return this.volumeLevel;
  }

  set volume(v: number) {
    this.volumeLevel = Math.max(0, Math.min(1, v));
    this.player.volume = this.volumeLevel;
  }

  /** Feed a raw keydown; the policy decides whether it makes a sound. */
  handleKeydown(e: PolicyInput & { timeStamp?: number }): void {
    const event = decide(e);
    if (!event || this.muted) return;
    const decision = this.selector.pick(event);
    const scheduledAt = this.player.play(decision);
    this.onKeystroke?.({
      event,
      keydownAt: e.timeStamp ?? scheduledAt,
      scheduledAt,
      outputLatencyMs: this.player.outputLatencyMs,
    });
  }
}
