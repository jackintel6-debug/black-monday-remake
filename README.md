# Black Monday Remake

## Project direction

Rebuild the 1998 *Black Monday* hot-seat market game as a modern 2D game. The separately held legacy source archive is the authority for the rules; that archive is not included in this repository. The board game is background only. Modernise presentation, accessibility, save handling, and delivery while preserving the source game's fixed-cent market rhythm and social trading loop.

## Current baseline

- Original: Object Pascal / Delphi VCL 3.0 Windows desktop application.
- Core: 2–8 local players, six asset categories, shared random market rolls, turn-based buy/sell phases, final net-worth ranking.
- Price movement: fixed increments of $0.05, $0.10, $0.15, $0.20, or $0.25, not percentages.
- Engine: Godot 4.8, 2D, with rules separated from presentation. Current MVP assumption is desktop-first local hot-seat.
- Existing legacy assets are reference material pending provenance and reuse review.

## Documents

- [Product brief](PRODUCT_BRIEF.md): audience, MVP scope, and technical direction.
- [Rules specification](RULES_SPEC.md): source-derived rules and open questions.
- [Redevelopment plan](DEVELOPMENT_PLAN.md): staged work, deliverables, and exit criteria.

## Project status

Godot 4.8 is available and the project lives in `GoDot/black-monday`. Product direction is recorded in `PRODUCT_BRIEF.md`. The prototype includes setup, source-inspired trade/market flow, fixed-cent events, trading, recent event history, standings, quick save/resume, an in-game rules dialog, explicit hot-seat handoff, original vector branding, and a six-asset price history chart reconstructed from market events. Interactive review confirmed setup validation, trade, handoff, fixed-cent market movement, quick save and load, three-player setup refresh, the chart, and the rules dialog. A short two-player, one-window match reached final standings; a saved trade turn resumed after stopping and relaunching the game. The responsive layout stacks game panels below 1000 window pixels, permits vertical scrolling on short windows, wraps the game header, and marks the selected asset with text as well as color. Persistent Normal/Large text and Normal/Reduced Motion settings are available on setup and in-game. Large text scales interface and chart labels; Reduced Motion skips movement pulses and reveals market results without spinning. Market rolls show sequential slot-style reels for category, cent amount, and action, slowing to each result before the next hot-seat handoff. When the category reel lands, the matching market-board asset is selected and the reel text matches its category accent. UP appears green, DOWN red, and DIVIDEND yellow. Each asset category has its own highlight accent, and share quantity resets to one at the start of each player's trade turn. The latest event also displays its direction and exact cent change next to the affected asset. Movement, recent-event, and result text wait until the dice reels finish. Recent events show the latest four rolls newest first without scrolling; Full History opens a separate window with all rolls newest first and their original chronological step numbers. A 900×600 Godot runtime review confirmed the stacked layout and scrolling; the project's saved 1280×800 dimensions were restored afterward. The previously run automated scenarios passed 237 checks, including malformed-save rejection and 100 seeded matches. No original files have been modified. The two legacy Word files were inspected read-only; see the redevelopment plan for findings.

## Rule scenario checks

From `GoDot/black-monday`, run `godot --headless --path . --script res://tests/rules_scenarios.gd`. The current scenario runner passes 237 checks covering fixed-cent moves, dividends, split/crash thresholds, trade validation, standings, turn transitions, save restoration and malformed saves, plus 100 deterministic seeded matches.

