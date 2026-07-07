/**
 * Autosave orchestration (design doc "Persistence discipline"):
 * fires only on user edits, debounced ~1s, flushed on window blur;
 * conflicts surface via the onConflict notice, never a dialog.
 *
 * The saver is injected so this logic tests without Tauri.
 */

export interface SaveOutcome {
  mtime_ms: number;
  conflict_sidecar: string | null;
}

export type SaveFn = (
  path: string,
  content: string,
  expectedMtimeMs: number | null,
) => Promise<SaveOutcome>;

export class Autosaver {
  private timer: ReturnType<typeof setTimeout> | null = null;
  private pending: string | null = null;
  private saving = false;
  private path: string | null = null;
  private lastMtimeMs: number | null = null;

  constructor(
    private save: SaveFn,
    private debounceMs = 1000,
    private onSaved?: (mtimeMs: number) => void,
    private onConflict?: (sidecarPath: string) => void,
    private onError?: (err: unknown) => void,
  ) {}

  /** Point at a document; mtime from load (or last save) arms conflict detection. */
  open(path: string, mtimeMs: number): void {
    this.timer && clearTimeout(this.timer);
    this.timer = null;
    this.pending = null;
    this.path = path;
    this.lastMtimeMs = mtimeMs;
  }

  get dirty(): boolean {
    return this.pending !== null || this.saving;
  }

  get currentPath(): string | null {
    return this.path;
  }

  get knownMtimeMs(): number | null {
    return this.lastMtimeMs;
  }

  /** External reload (focus, clean buffer) resets the conflict baseline. */
  adoptDiskState(mtimeMs: number): void {
    this.lastMtimeMs = mtimeMs;
  }

  /** Call on every user edit with the full serialized markdown. */
  changed(content: string): void {
    if (!this.path) return;
    this.pending = content;
    this.timer && clearTimeout(this.timer);
    this.timer = setTimeout(() => void this.flush(), this.debounceMs);
  }

  /** Immediate write of anything pending — call on window blur and file switch. */
  async flush(): Promise<void> {
    if (this.timer) {
      clearTimeout(this.timer);
      this.timer = null;
    }
    if (this.pending === null || !this.path || this.saving) return;
    const content = this.pending;
    this.pending = null;
    this.saving = true;
    let succeeded = false;
    try {
      const result = await this.save(this.path, content, this.lastMtimeMs);
      succeeded = true;
      this.lastMtimeMs = result.mtime_ms;
      this.onSaved?.(result.mtime_ms);
      if (result.conflict_sidecar) this.onConflict?.(result.conflict_sidecar);
    } catch (err) {
      // Failed save: put the content back so the NEXT edit/flush retries.
      // No auto-retry here — a persistently failing disk must not spin.
      this.pending = this.pending ?? content;
      this.onError?.(err);
    } finally {
      this.saving = false;
    }
    // An edit landed mid-save → persist it too (only after success, so a
    // failing save can't recurse).
    if (succeeded && this.pending !== null) await this.flush();
  }
}
