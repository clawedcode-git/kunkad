# TODOS

## Sentence-level focus mode (post-v1 design debt)
- **What:** Finer focus grain — dim everything except the current sentence (iA Writer's signature mode), on top of v1's block-level focus.
- **Why:** The deepest version of the product's focus promise; deliberately cut from v1 by design review decision D14 (2026-07-07).
- **Pros:** Most immersive writing mode possible; pairs naturally with typewriter scroll.
- **Cons:** Sentence segmentation is genuinely hard (abbreviations, quotes, ellipses); payoff unknown until block-level focus is lived with.
- **Context:** See "Focus unit definition" in the design doc and DESIGN.md's Focus mode section.
- **Depends on / blocked by:** v1 shipped; block-level focus proven in daily use.

## Distribution pipeline (post-v1)
- **What:** GitHub Actions workflow (tauri-action) building a signed, notarized .dmg published to GitHub Releases; optionally a Homebrew cask after that.
- **Why:** The design doc defers distribution deliberately (v1 is a personal build). This entry keeps the deferral findable.
- **Pros:** When someone asks to try KunKad, shipping is a day, not a project.
- **Cons:** Requires an Apple Developer ID ($99/yr) for notarization; no value until someone besides the author wants a build.
- **Context:** Design doc `~/.gstack/projects/kunkad/onyx-main-design-20260707-011756.md`, Distribution Plan section. Trigger: "after you're writing in it daily."
- **Depends on / blocked by:** v1 shipped; Apple Developer account.

## Hardcore forward-only drafting mode (v1.5)
- **What:** Optional mode where backspace strikes through instead of erasing (with the correct backspace clunk), plus a margin bell that dings near a soft line-length goal.
- **Why:** Converts the sound layer from decoration into a writing-method thesis — forward-only first drafts. Typora/iA Writer structurally can't copy it without betraying their identity.
- **Pros:** The most original feature idea from the design session; unique identity.
- **Cons:** Changes how you write — needs real v1 daily use first to validate the desire; touches editor keymap + feel engine.
- **Context:** Proposed by the cross-model cold read during /office-hours (2026-07-07); parked at v1.5 in the design doc's Next Steps.
- **Depends on / blocked by:** v1 shipped + two weeks of daily writing (the doc's own trigger).
