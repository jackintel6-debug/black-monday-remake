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

Godot 4.8 is available and the project lives in `GoDot/black-monday`. Product direction is recorded in `PRODUCT_BRIEF.md`. The prototype includes setup, source-inspired trade/market flow, events, trading, event history, standings, quick save/resume, an in-game rules dialog, explicit hot-seat handoff, and original vector branding. It has not yet been opened or reviewed in a running Godot window. No original files have been modified. The two legacy Word files were inspected read-only; see the redevelopment plan for findings.
