# Redevelopment plan

## Product goal

Make a modern, approachable version of the original *Black Monday* local multiplayer game while retaining its source-defined rules and identity. The first release target is a complete local hot-seat game; online play and new game modes are outside the initial scope unless later requested.

## Stage 0 — Rules and content audit

**Work:** Finish documenting source rules, compare source branches across all six assets, inspect the two legacy Word documents, inventory media and their provenance, and record the registration-gated behavior.

**Deliverables:** `RULES_SPEC.md`, source discrepancy list, media inventory/provenance list, and an explicit set of resolved decisions.

**Exit:** Every rule affecting prices, dividends, trading, turn order, match length, ranking, and save/resume has an agreed interpretation.

**Status:** Source review and first rules baseline complete. Both Word 97 `.doc` files were inspected read-only with the bundled runtime. “Black Monday - factual Info.doc” contains a short account of the October 19, 1987 crash and its market context; it is historical flavor, not a rules source. “Game problems.doc” exposes the text “Game problems — 1625.00 on hand — afford 1300.00 — gold 1.25” followed by “Won’t work.” It also identifies Geoff Fulop and the date-like document title “1625,” but the available text does not reveal the reproduction steps or full intended behavior. Treat this as a lead for later investigation, not a settled rule. The registration utility source was inspected and appears to generate the same name/phone registration code used by the game.

## Stage 1 — Product direction and scope

**Work:** Confirm target platforms, screen/input requirements, audience, accessibility baseline, session-length goals, visual direction, and asset licensing/reuse. Keep the initial scope to local hot-seat play.

**Deliverable:** Product brief with MVP scope and acceptance criteria.

**Exit:** Platform and release target selected; identity and asset decisions recorded.

**Status:** Product direction is in `PRODUCT_BRIEF.md`: desktop-first local hot-seat MVP in Godot 4.8. Windows is the assumed first desktop target; this can be revisited before packaging.

## Stage 2 — Rules-first playable prototype

**Work:** Build engine-independent game state and event resolution, with seeded randomness for reproducible development scenarios. Use integer cents and shared data-driven logic for all assets.

**Deliverable:** Click-through prototype for setup, market events, trade turns, and final ranking.

**Exit:** Scenarios covering each event, threshold, trade validation, phase transition, and tie handling agree with the approved rules.

**Status:** Rules/state layer is in `GoDot/black-monday/scripts/market_rules.gd` and `match_state.gd`; the current phase flow is wired into the screen. Source-flow review confirms an opening trade window, then a market batch after every trade window (including the final one); the source increments the entered buy/sell setting by one. The Godot UI exposes the final total directly, defaulting to the source's 8 total windows. Added `GoDot/black-monday/tests/rules_scenarios.gd`, a dependency-free headless scenario runner. It currently passes 237 checks covering cent moves, invalid events, dividends, split/crash boundaries, trading limits, net worth, market/trade phases, final-market behavior, save/random-state restoration, malformed saves, and 100 deterministic seeded matches. A running Godot 4.8 review also confirmed setup, a whole-share purchase, player handoff, and market event resolution. Manually confirmed that a blank player name is rejected with a clear inline “Every player needs a name.” message.

## Stage 3 — UX and visual prototype

**Work:** Design the market board, player holdings, cash, event history, active phase, handoff, and trading controls. Replace repeated blocking message boxes with readable event cards and an optional handoff screen. Establish a visual direction that carries the original stock-floor character.

**Deliverable:** One complete, readable sample match with placeholder artwork.

**Exit:** Players can explain current market prices, the latest event, whose turn it is, and how to trade without relying on a separate help document.

**Status:** The scene includes setup, a market board with prices and active-player holdings, player trading, recent event history, standings, a pass-device handoff between private trade turns, and a six-asset price history chart reconstructed from event history. Each asset line scales to its own observed range so fixed-cent moves remain visible; exact current prices appear beside the chart. Original vector branding is in `GoDot/black-monday/assets/brand/ticker_mark.svg`. The running Godot review confirmed the chart layout, live event-log updates, wrapped rules dialog, three-player setup refresh, blank-name rejection, and a complete short match through final standings. The auto-scaled chart showed both fixed-cent moves and exact prices. A stale setup control reference was fixed after the debugger exposed it. The latest automated suite passes 237 checks, including 100 deterministic seeded matches. Audio, animation, review at default match length, and responsive checks remain open.

## Stage 4 — Complete local game

**Work:** Implement full game setup, all market and trading rules, standings, help, settings, pause/resume, versioned saves, and error handling.

**Deliverable:** Feature-complete local game build.

**Exit:** A match can be started, played, saved, resumed, completed, and reviewed from final standings.

**Status:** Added a versioned JSON save snapshot containing prices, players, portfolios, current phase and active player, roll/trade progress, event history, and random-generator state. The game screen has quick Save/Load controls, setup-screen resume, and an in-game rules dialog. Quick save/load were exercised in the running build and showed confirmation feedback. Scenario checks verify restoration of an in-progress market phase, event history, holdings, progress, and random generator state, and reject malformed saves including missing prices and invalid player/phase data. Manually saved a match at Player 2's trade turn, stopped and relaunched the running game, and confirmed Resume restored that turn. The packaged game was played through its default eight-window length and reached final standings. A corrupted on-disk save has not yet been used to exercise the user-facing recovery notice.

## Stage 5 — Art, audio, accessibility, and polish

**Work:** Replace/adapt legacy art after provenance decisions; create price and event animations, sound mix, onboarding, text scaling, color-independent up/down signals, reduced motion, and audio controls. Support target aspect ratios and input methods.

**Deliverable:** Polished release candidate.

**Exit:** All core information remains clear with sound off, reduced motion enabled, or color perception differences; animation does not obscure market state.

**Status:** Responsive layout work is in `GoDot/black-monday/scripts/main.gd`: the market, trade controls, chart, and event history switch to a vertical stack below 1000 window pixels, and the page can scroll vertically in short viewports. The header wraps, and selected-asset state has a text marker as well as its color treatment. A 900×600 Godot runtime review confirmed the market and turn panels stack vertically and the full screen is reachable by scrolling. A persistent Normal/Large text control is available on setup and the match header; labels, buttons, inputs, chart text, and recent event text scale together. The setting persists after restart. A Normal/Reduced Motion control is also available in setup and the match header and persists after restart. Latest market events show direction and the exact cent movement beside the affected asset, with UP and its amount in green and DOWN and its amount in red; the movement label appears when the reels finish. The recent events panel shows the latest four rolls with newest first and no scrolling; a separate window shows the complete roll history newest first, retaining each roll's chronological step number. Normal mode adds a brief scale pulse to the affected asset row, while Reduced Motion skips it. Market rolls have three sequential slot-style reels for category, cent amount, and action. Each cycles quickly then slows to the actual result; Reduced Motion reveals the result without spinning. When the category reel lands, the matching market-board asset is selected and its reel text uses the same category accent. UP is green, DOWN is red, and DIVIDEND is yellow in the action reel. The roller is identified during the animation and the next hot-seat handoff waits until it finishes. Category selection accents are distinct, and the share quantity returns to one for each new player's trade turn. The temporary viewport test dimensions were reverted and the project remains at 1280×800. A Godot runtime review confirmed the reels settle in sequence, the Transportation category fits on one line at the standard window size, and the board, recent history, and result notice reveal after the reels finish. Reduced Motion displayed the result directly. The sound settings dialog exposes a persistent effects toggle and volume slider; short generated cues cover successful buys, sells, and completed market rolls, avoiding legacy audio with unverified reuse rights. New BUY, SELL, MARKET, and ROLL preview buttons have been added to the dialog and disable when effects are off. A generated, looping dice-rattle cue with softer rounded clicks now runs through the three reel sequence and stops when the result settles; turning effects off also stops it. A proposed generated crowd-reaction effect was dropped after review; the game retains its existing buy, sell, market, and dice-roll sounds. The first in-game roll exposed a freed audio-player reference because the screen rebuild cleanup did not preserve the new player; `_clear()` now preserves it alongside the other persistent controls. A later sound-toggle crash was traced to rebuilding the game screen during the reel animation, freeing a reel label; sound toggles now update the existing UI in place and synchronize the roll cue immediately, including when sound is enabled midway through a roll. A headless Godot editor scan completed after these fixes without GDScript errors. A packaged build review confirmed the sound toggle, preview controls, and volume slider remain responsive; the user has since listened to and verified the sound set. A setup-accessible HOW TO PLAY guide now explains the aim, buy/sell flow, fixed-cent moves, dividends, split and crash thresholds, and final market batch; it is also available during a match. Its crash wording follows the source code's zero-or-below rule. The guide was opened and reviewed in the Godot runtime. An accessibility review found and fixed recent event text that did not follow the Large Text setting. The latest runtime review found and fixed a wrapped DIVIDEND reel label at Large Text by widening the action column; the recent event messages were also confirmed larger in the current build. In a short live match, Large Text enlarged event messages and the match remained reachable by scrolling; sound OFF/ON and restoration of the Normal/ON settings were confirmed. Market directions and movement amounts are shown in text as well as color. Returning to setup now clears stale market notices. The narrow-window review at about 960 pixels confirmed the board and turn panels stack vertically, the reels and trade controls remain in the view, and the chart plus recent events are reachable by scrolling. The window was returned to its standard width without advancing the match. `ASSET_PROVENANCE.md` inventories the legacy media and source/compiled duplicates. No legacy assets are cleared for reuse, and the help text's attribution does not establish a license. The user has listened to and verified the current sound effects. Legacy audio/video remain excluded from release packages. Any future artwork replacement still requires provenance and licensing review.

## Stage 6 — Validation and release

**Work:** Verify the rules against approved scenarios, test save migration and recovery, conduct usability sessions, package for selected platforms, and prepare a release checklist and support notes.

**Deliverable:** Release builds and handoff documentation.

**Exit:** Rules, saves, accessibility expectations, and target-platform packaging meet the agreed acceptance criteria.

**Status:** Windows x86_64 templates and a Windows Desktop preset are installed/configured; the default two-player match (8 windows and 80 market events) and one-window two- and eight-player packaged matches completed. The scenario runner passes 237 checks, and the headless editor scan reports no script parse errors. Trade/market save restoration, four-event recent history, newest-first numbered history through step 80, fixed-cent moves/dividends, standings, accessibility controls, audio controls, source-matched tie handling, and malformed-save recovery were reviewed. The project is versioned `0.1.0`, uses the documented remake brand mark as its app icon, and has concise handoff notes in `RELEASE_NOTES.md`. The malformed-save UI test used a temporary workspace-only path; the production `user://` path was restored. The final Windows build was re-exported and launched successfully, and its executable/PCK checksums are recorded in `RELEASE_CHECKLIST.md`.

## Initial MVP acceptance criteria

- Supports 2–8 local players with configurable names and match length.
- Uses six source-defined assets, $1.00 starting price, and $25,000 starting cash.
- Uses fixed-cent event values of 5, 10, 15, 20, or 25 cents per share.
- Implements up/down/dividend, split, crash, buy/sell, net-worth ranking, and hot-seat handoff.
- Clearly displays every asset's price, every player's cash and holdings, and recent event history.
- Saves and restores the entire match state, including exact phase and turn position.
- Includes a concise in-game explanation of the rules and controls.
