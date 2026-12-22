# Product brief

## Goal

Create a modern 2D version of the source-code-defined *Black Monday*: a quick-to-read, high-energy market game for people sharing one screen. The first milestone is a desktop-first local hot-seat game. Make market events, risk, and player turns clear while retaining the original’s dramatic splits, crashes, dividends, and trading rhythm.

## Audience and play

- 2–8 players on one device.
- Pass-and-play setup and turn handoff.
- Configurable match length, retaining original defaults where practical.
- Accessible to players unfamiliar with the historical board game or financial terminology.

## MVP features

- Six source-defined asset categories and fixed-cent market events.
- Buy and sell whole shares with cash and affordability feedback.
- Dividends, splits, crashes, holdings, cash, net worth, leader display, and final ranking.
- Clear current phase, active player, prices, player portfolios, and event history.
- Pause and resume; versioned complete-match saves in a later stage.
- In-game rules summary, sound and motion controls, and readable scalable UI.

## Product principles

1. Show prices, direction, recent events, cash, and holdings where players can find them.
2. Make each event consequential, then leave the resulting state visible and readable.
3. Make hot-seat handoff explicit and avoid exposing a player's trade decisions prematurely.
4. Explain why a trade is invalid and exactly how an event changes holdings.
5. Preserve source rules; do not substitute percentage-based movement or real-world market simulation.

## Technical direction

- Godot 4.8 project, 2D, desktop-first.
- GDScript rules/state layer separated from scene and UI presentation.
- Integer cents for cash/prices and integer shares.
- Seedable random generator for reproducible development scenarios.
- Legacy media and branding remain references until provenance and reuse decisions are made.

## Deferred beyond the MVP

Online multiplayer, AI opponents, campaign/level structure, real-world market data, monetization, and platform-specific console/mobile features.

## Assumptions to revisit

- Windows is the first desktop target; macOS/Linux exports can follow when packaging needs are known.
- The exact meaning of the legacy round and buy/sell prompts needs a source-flow decision before the full match loop is locked.
- No legacy artwork is assumed cleared for reuse.
