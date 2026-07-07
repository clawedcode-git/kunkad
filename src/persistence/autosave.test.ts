import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { Autosaver, type SaveFn } from "./autosave";

describe("Autosaver", () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  function make(overrides?: { save?: SaveFn }) {
    const calls: { path: string; content: string; expected: number | null }[] = [];
    const conflicts: string[] = [];
    const save: SaveFn =
      overrides?.save ??
      (async (path, content, expected) => {
        calls.push({ path, content, expected });
        return { mtime_ms: 1000 + calls.length, conflict_sidecar: null };
      });
    const saver = new Autosaver(save, 1000, undefined, (s) => conflicts.push(s));
    return { saver, calls, conflicts };
  }

  it("debounces a typing burst into exactly one write", async () => {
    const { saver, calls } = make();
    saver.open("/w/a.md", 1);
    for (let i = 0; i < 25; i++) {
      saver.changed(`draft ${i}`);
      vi.advanceTimersByTime(100); // steady typing, always inside the window
    }
    expect(calls).toHaveLength(0); // still typing — nothing written
    await vi.advanceTimersByTimeAsync(1000);
    expect(calls).toHaveLength(1);
    expect(calls[0].content).toBe("draft 24");
  });

  it("does not save untouched documents (no edit → no write)", async () => {
    const { saver, calls } = make();
    saver.open("/w/a.md", 1);
    await vi.advanceTimersByTimeAsync(60_000);
    expect(calls).toHaveLength(0);
    expect(saver.dirty).toBe(false);
  });

  it("flush() on blur writes immediately", async () => {
    const { saver, calls } = make();
    saver.open("/w/a.md", 1);
    saver.changed("mid-thought");
    await saver.flush();
    expect(calls).toHaveLength(1);
    expect(calls[0].expected).toBe(1); // conflict baseline from open()
  });

  it("tracks mtime across saves for conflict detection", async () => {
    const { saver, calls } = make();
    saver.open("/w/a.md", 1);
    saver.changed("v1");
    await saver.flush();
    saver.changed("v2");
    await saver.flush();
    expect(calls[1].expected).toBe(1001); // mtime returned by save #1
  });

  it("surfaces conflicts through onConflict", async () => {
    const save: SaveFn = async () => ({ mtime_ms: 2, conflict_sidecar: "/w/a.conflict.md" });
    const { saver, conflicts } = make({ save });
    saver.open("/w/a.md", 1);
    saver.changed("mine");
    await saver.flush();
    expect(conflicts).toEqual(["/w/a.conflict.md"]);
  });

  it("keeps content pending when a save fails, then retries on next flush", async () => {
    let fail = true;
    const calls: string[] = [];
    const save: SaveFn = async (_p, content) => {
      if (fail) throw new Error("disk full");
      calls.push(content);
      return { mtime_ms: 2, conflict_sidecar: null };
    };
    const saver = new Autosaver(save, 1000);
    saver.open("/w/a.md", 1);
    saver.changed("precious words");
    await saver.flush();
    expect(saver.dirty).toBe(true); // failure must not drop the buffer
    fail = false;
    await saver.flush();
    expect(calls).toEqual(["precious words"]);
    expect(saver.dirty).toBe(false);
  });

  it("an edit landing mid-save is persisted immediately after", async () => {
    const calls: string[] = [];
    let resolveFirst!: () => void;
    const gate = new Promise<void>((r) => (resolveFirst = r));
    const save: SaveFn = async (_p, content) => {
      calls.push(content);
      if (calls.length === 1) await gate;
      return { mtime_ms: 1000 + calls.length, conflict_sidecar: null };
    };
    const saver = new Autosaver(save, 1000);
    saver.open("/w/a.md", 1);
    saver.changed("v1");
    const firstFlush = saver.flush();
    saver.changed("v2"); // lands while save #1 is in flight
    resolveFirst();
    await firstFlush;
    expect(calls).toEqual(["v1", "v2"]);
  });

  it("open() resets pending state so file switches never cross-save", async () => {
    const { saver, calls } = make();
    saver.open("/w/a.md", 1);
    saver.changed("belongs to a");
    saver.open("/w/b.md", 2); // switch without flush (caller flushes first in real flow)
    await vi.advanceTimersByTimeAsync(2000);
    expect(calls).toHaveLength(0); // stale content must not land in b.md
  });
});
