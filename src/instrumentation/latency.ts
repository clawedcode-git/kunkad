import type { KeystrokeTiming } from "../feel-engine/engine";

/**
 * Latency harness — this IS the spike gate (design doc):
 *   keydown→sound ≤ ~20ms INCLUDING AudioContext output latency,
 *   keydown→paint ≤ ~16ms (one 60Hz frame),
 * measured on empty AND 10k-word documents.
 *
 * sound = keydown→source.start() software time + outputLatency (the JS-side
 * number alone flatters WebKit — eng review, outside voice #3).
 * paint = keydown→double-rAF (first frame presented after the keystroke).
 */

interface Stats {
  p50: number;
  p95: number;
  max: number;
  n: number;
}

function percentile(sorted: number[], p: number): number {
  if (sorted.length === 0) return 0;
  const idx = Math.min(sorted.length - 1, Math.floor((p / 100) * sorted.length));
  return sorted[idx];
}

class Series {
  private values: number[] = [];
  constructor(private cap = 2000) {}

  push(v: number): void {
    this.values.push(v);
    if (this.values.length > this.cap) this.values.shift();
  }

  stats(): Stats {
    const sorted = [...this.values].sort((a, b) => a - b);
    return {
      p50: percentile(sorted, 50),
      p95: percentile(sorted, 95),
      max: sorted[sorted.length - 1] ?? 0,
      n: sorted.length,
    };
  }
}

export class LatencyHarness {
  private sound = new Series();
  private paint = new Series();
  private outputLatencyMs = 0;
  private el: HTMLElement;

  constructor(container: HTMLElement) {
    this.el = document.createElement("div");
    this.el.id = "harness";
    container.appendChild(this.el);
  }

  /** Wire as FeelEngine.onKeystroke. */
  recordKeystroke = (t: KeystrokeTiming): void => {
    this.outputLatencyMs = t.outputLatencyMs;
    this.sound.push(t.scheduledAt - t.keydownAt + t.outputLatencyMs);
    // First presented frame after this keystroke: rAF fires before paint of
    // the NEXT frame, so the second rAF timestamp is the presented one.
    const keydownAt = t.keydownAt;
    requestAnimationFrame(() =>
      requestAnimationFrame((paintTime) => {
        this.paint.push(paintTime - keydownAt);
        this.render();
      }),
    );
  };

  toggle(): void {
    this.el.classList.toggle("visible");
    this.render();
  }

  get visible(): boolean {
    return this.el.classList.contains("visible");
  }

  private render(): void {
    if (!this.visible) return;
    const s = this.sound.stats();
    const p = this.paint.stats();
    const fmt = (x: number) => x.toFixed(1).padStart(6);
    this.el.textContent =
      `keydown→sound  p50 ${fmt(s.p50)}  p95 ${fmt(s.p95)}  max ${fmt(s.max)}  (incl. output ${this.outputLatencyMs.toFixed(1)}ms)\n` +
      `keydown→paint  p50 ${fmt(p.p50)}  p95 ${fmt(p.p95)}  max ${fmt(p.max)}  n=${s.n}\n` +
      `gate: sound ≤20  paint ≤16   ⌘⇧L hide · ⌘⇧D 10k-word doc`;
  }
}

/** The big-doc gate: ~10k words of plausible prose as markdown. */
export function tenKWordDoc(): string {
  const sentence =
    "The platform at Hubballi was nearly empty by the time the announcement crackled through, and Meera pulled her shawl tighter against the diesel wind. ";
  const para = sentence.repeat(6).trim();
  const parts: string[] = ["# The Night Train — load test\n"];
  // ~24 words/sentence × 6 = ~144 words per paragraph; 70 paragraphs ≈ 10k.
  for (let i = 0; i < 70; i++) {
    if (i % 10 === 0) parts.push(`\n## Chapter ${i / 10 + 1}\n`);
    parts.push(para + "\n");
  }
  return parts.join("\n");
}
