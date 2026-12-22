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

**Status:** Rules/state layer is in `GoDot/black-monday/scripts/market_rules.gd` and `match_state.gd`; the current phase flow is wired into the screen. Source-flow review confirms an opening trade window, then a market batch after every trade window (including the final one); the source increments the entered buy/sell setting by one. The Godot UI exposes the final total directly, defaulting to the source's 8 total windows. The prototype has not yet been launched or checked in Godot, so syntax and interactive behavior remain unverified.

## Stage 3 — UX and visual prototype

**Work:** Design the market board, player holdings, cash, event history, active phase, handoff, and trading controls. Replace repeated blocking message boxes with readable event cards and an optional handoff screen. Establish a visual direction that carries the original stock-floor character.

**Deliverable:** One complete, readable sample match with placeholder artwork.

**Exit:** Players can explain current market prices, the latest event, whose turn it is, and how to trade without relying on a separate help document.

**Status:** The scene includes setup, a market board with prices and active-player holdings, player trading, event history, standings, and a pass-device handoff between private trade turns. Original vector branding is in `GoDot/black-monday/assets/brand/ticker_mark.svg`. The screen has not been reviewed in a running Godot window.

## Stage 4 — Complete local game

**Work:** Implement full game setup, all market and trading rules, standings, help, settings, pause/resume, versioned saves, and error handling.

**Deliverable:** Feature-complete local game build.

**Exit:** A match can be started, played, saved, resumed, completed, and reviewed from final standings.

**Status:** Added a versioned JSON save snapshot containing prices, players, portfolios, current phase and active player, roll/trade progress, event history, and random-generator state. The game screen has quick Save/Load controls, setup-screen resume, and an in-game rules dialog. Save/resume paths have not yet been exercised in a running build.

## Stage 5 — Art, audio, accessibility, and polish

**Work:** Replace/adapt legacy art after provenance decisions; create price and event animations, sound mix, onboarding, text scaling, color-independent up/down signals, reduced motion, and audio controls. Support target aspect ratios and input methods.

**Deliverable:** Polished release candidate.

**Exit:** All core information remains clear with sound off, reduced motion enabled, or color perception differences; animation does not obscure market state.

**Status:** Began the art/UX pass with an original vector market mark and share counts visible beside prices. Audio, animation, display scaling, and a full accessibility pass remain open; source audio/video is not assumed reusable.

## Stage 6 — Validation and release

**Work:** Verify the rules against approved scenarios, test save migration and recovery, conduct usability sessions, package for selected platforms, and prepare a release checklist and support notes.

**Deliverable:** Release builds and handoff documentation.

**Exit:** Rules, saves, accessibility expectations, and target-platform packaging meet the agreed acceptance criteria.

## Initial MVP acceptance criteria

- Supports 2–8 local players with configurable names and match length.
- Uses six source-defined assets, $1.00 starting price, and $25,000 starting cash.
- Uses fixed-cent event values of 5, 10, 15, 20, or 25 cents per share.
- Implements up/down/dividend, split, crash, buy/sell, net-worth ranking, and hot-seat handoff.
- Clearly displays every asset's price, every player's cash and holdings, and recent event history.
- Saves and restores the entire match state, including exact phase and turn position.
- Includes a concise in-game explanation of the rules and controls.
