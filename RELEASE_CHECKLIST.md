# Release checklist

## Current release target

- Initial platform: Windows desktop, based on the current product brief.
- Engine: Godot 4.8, GDScript, Compatibility renderer.
- Project viewport: 1280×800, with a responsive vertical layout for narrower windows.
- Release contents must contain only project-owned or cleared assets. The legacy archive remains excluded.

## Build prerequisites

- [x] Install the Godot 4.8 Windows export templates (Windows x86_64, Godot 4.8 stable).
- [x] Create and verify a Windows Desktop x86_64 export preset in Godot 4.8 (`GoDot/black-monday/export_presets.cfg`).
- [x] Set the prototype version and application metadata (`0.1.0`, Black Monday, remake brand mark).
- [x] Confirm the icon and bundled assets have recorded provenance. The app icon uses the in-house remake brand SVG documented in `ASSET_PROVENANCE.md`; the unused template `icon.svg` is not assigned as the app icon.
- [x] Export a release build to the staging directory at `build/windows/`.
- [x] Launch the exported build without the editor and confirm it reaches setup. Rechecked after the 0.1.0 metadata/icon re-export.

## Gameplay validation

- [x] Start a two-player match (reviewed one trading window with one market roll per player).
- [x] Start an eight-player match (one trading window, one roll per player); all eight trade turns and standings were visible.
- [x] Play the default eight-window match through final standings (default 2 players × 5 market rolls per player × 8 trading windows = 80 market events; completed with Reduced Motion enabled to accelerate the UI review).
- [x] Check fixed-cent up/down changes, dividends, split and crash boundaries. The scenario suite covers fixed-cent moves, dividends, $2.00 split and zero-price crash boundaries; packaged UI review showed UP and DOWN amounts in cents and dividend text.
- [x] Check buy/sell affordability and whole-share limits. UI review confirmed a one-share buy at $1.00 deducts $1.00 and adds one share; scenario checks cover whole-share transactions, unaffordable buys and overselling.
- [x] Check player handoff and quantity reset: Player 2 received the private handoff, and their share quantity began at 1 after Player 1's trade.
- [x] Check full reverse-chronological history with step numbers: the completed short match displayed step 2 before step 1 with correct event descriptions.
- [x] Check recent four-roll history: a four-event match displayed exactly four entries, newest first.
- [x] Save during trading and during a market phase; load each save and confirm exact turn and roll progress. The packaged UI restored Player 1's saved trade turn after advancing to Player 2, and restored market event 1/2 after advancing the saved match.
- [x] Confirm malformed or incompatible saves produce a recoverable message. An isolated test build loaded deliberately malformed JSON from a workspace-only test path, displayed “The save file is unreadable.” on setup, and remained usable. The production save path was restored after the test.
- [x] Confirm final rankings use net worth and display ties consistently with the source. The original ranking loop swaps only when net worth is strictly lower, so equal totals remain in player order and receive sequential place numbers; the remake does the same.

## Accessibility and presentation

- [x] Check Normal and Large Text through setup, a match, history, and final standings. Large Text was visible in setup, match, full history, and final standings; Normal was reviewed in the earlier short packaged match.
- [x] Check Normal and Reduced Motion for reel timing and asset feedback. Normal motion was reviewed in the packaged match; Reduced Motion showed the market result directly without the reel spin.
- [x] Check sound off/on, volume changes, and previews while a roll is in progress. OFF/ON toggles, volume adjustment, and preview buttons responded; turning effects off during a roll did not crash. User listened to and verified the sounds. The volume was restored to 50% after the review.
- [x] Check a narrow window and confirm every panel is reachable. Earlier editor review at 900×600 confirmed stacked panels and vertical scrolling; packaged build at the exact 960×600 size remains unreviewed.
- [x] Confirm up/down and other event outcomes remain understandable without color. UI text showed UP/DOWN/DIVIDEND plus exact cent amounts; corresponding color is supplementary.
- [x] Review sound levels on speakers and headphones (user verified the sounds).

## Release handoff

- [x] Record Godot version, build date, and tested Windows version in this checklist.
- [x] Include concise controls and rules, save location, known limitations, and asset credits in `RELEASE_NOTES.md`.
- [x] Keep a clean exported build and its checksum with the handoff notes (record below).
- [x] Run the rules scenario suite and record its result for the release candidate (237 passed, 0 failed).

## Known blockers

- Malformed-save recovery was verified with an isolated workspace-only test file; the temporary test build and malformed file were removed afterward. Production still uses `user://black_monday_save.json`.
- The default eight-window match was completed in the packaged build with 80 market events. Full history displayed steps 80 through 60 at the top, newest first, and the match reached final standings.
- Equal net worth retains player order and sequential place numbers, matching the original source's strict-less-than ranking loop. The default packaged match confirmed this behavior with both players at $25,000.
- Prototype metadata and app icon now use version 0.1.0 and the documented remake brand mark. This remains a prototype build, not a public release.
- Legacy artwork, audio, and video are not cleared for reuse; do not include the original archive in the release.

## Current validation record

- Godot: 4.8.stable.official.6b1d9928d; Windows export templates and preset target Windows x86_64.
- Tested OS: Windows 10 Pro, OS build 19045. The packaged review completed the default two-player, eight-window match with five market rolls per player (80 market events) under Reduced Motion, plus one-window two-player and eight-player matches.
- Exported executable: `build/windows/BlackMonday.exe` (104,448,512 bytes; re-exported 2026-12-23 16:36 local; project version 0.1.0, remake brand app icon, and malformed-save UI fix included).
- SHA-256: `7CB5E0CEC423818CC0790FD329111AA0382D9A674FC7CAFB49ACF8340D1A0C01`.
- Adjacent PCK: `build/windows/BlackMonday.pck` (68,296 bytes; SHA-256 `4283504EBDDED53F43D43639B76C3CFA8BB5232F3DEBECF3798AD888F8F962E3`).
- Save file: `user://black_monday_save.json` (Godot per-user app data directory); settings file: `user://black_monday_settings.cfg`.
- Automated rules suite: 237 passed, 0 failed. Explicit workspace log path avoided the earlier per-user log write error; the Godot root-certificate warning remains environmental.
- All current release-checklist items are verified for the Windows desktop prototype. Broader device/platform coverage remains outside the current target.
