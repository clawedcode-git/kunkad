import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { parseSoundpack } from "./soundpack";

const here = dirname(fileURLToPath(import.meta.url));

// Integration: the shipped olympia pack must always parse. Regenerate with
// `bun run soundpack` if this fails after editing the generator.
describe("generated olympia pack", () => {
  it("parses and voices every kind distinctly", () => {
    const config = readFileSync(
      join(here, "../../public/soundpacks/olympia/config.json"),
      "utf8",
    );
    const pack = parseSoundpack(config);
    expect(pack.name).toBe("olympia");
    expect(pack.pools.char.length).toBeGreaterThanOrEqual(4);
    expect(pack.pools.space).not.toEqual(pack.pools.char);
    expect(pack.pools.return).not.toEqual(pack.pools.char);
    expect(pack.pools.backspace).not.toEqual(pack.pools.char);
    expect(pack.ding).toBeDefined();
  });
});
