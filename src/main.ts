import { createEditor } from "./editor/setup";
import { FeelEngine } from "./feel-engine/engine";
import { LatencyHarness, tenKWordDoc } from "./instrumentation/latency";
import "./styles/tokens.css";

const SPIKE_DOC = `# KunKad

Type. That's the whole spike.

The gate: keydown to sound in under twenty milliseconds, keydown to paint inside one frame — measured here, honestly, before anything else gets built. Toggle the numbers with **⌘⇧L**, load the ten-thousand-word document with **⌘⇧D**, silence the machine with **⌘⇧M**.

Write five hundred real words and answer the only question that matters: does the fantasy survive contact with WebKit?
`;

async function boot(): Promise<void> {
  const editorRoot = document.getElementById("editor")!;
  const strip = document.getElementById("strip")!;
  const harness = new LatencyHarness(document.body);

  // Sound engine: the soul loads first. A missing/broken pack must never
  // brick the editor — degrade to silence with a visible notice.
  let engine: FeelEngine | null = null;
  try {
    engine = await FeelEngine.load("/soundpacks/olympia");
    engine.onKeystroke = harness.recordKeystroke;
  } catch (err) {
    console.error("soundpack failed to load", err);
  }

  let editor = await createEditor(editorRoot, SPIKE_DOC);

  const renderStrip = () => {
    const words = (editorRoot.textContent ?? "").trim().split(/\s+/).filter(Boolean).length;
    const sound = engine ? (engine.muted ? "♪ muted" : `♪ ${engine.packName}`) : "♪ failed — typing silently";
    strip.textContent = `${words} words · ${sound}`;
  };

  // Feel-engine adapter: capture-phase keydown on the editor root. The
  // policy inside the engine decides what actually sounds.
  editorRoot.addEventListener(
    "keydown",
    (e: KeyboardEvent) => {
      engine?.resume(); // AudioContexts start suspended until a user gesture
      engine?.handleKeydown(e);
    },
    { capture: true },
  );
  editorRoot.addEventListener("keyup", renderStrip);

  // Spike shortcuts (not the final keyboard map — see DESIGN.md for that).
  window.addEventListener("keydown", async (e: KeyboardEvent) => {
    if (!(e.metaKey && e.shiftKey)) return;
    switch (e.code) {
      case "KeyM": // mute toggle
        if (engine) engine.muted = !engine.muted;
        renderStrip();
        e.preventDefault();
        break;
      case "KeyL": // latency overlay
        harness.toggle();
        e.preventDefault();
        break;
      case "KeyD": {
        // 10k-word document — the big-doc half of the gate.
        editor.destroy();
        editorRoot.replaceChildren();
        editor = await createEditor(editorRoot, tenKWordDoc());
        renderStrip();
        e.preventDefault();
        break;
      }
    }
  });

  renderStrip();
  // Put the caret on the page immediately: launch → typing, nothing between.
  (editorRoot.querySelector(".ProseMirror") as HTMLElement | null)?.focus();
}

boot().catch((err) => {
  console.error("boot failed", err);
  document.body.textContent = `KunKad failed to start: ${err}`;
});
