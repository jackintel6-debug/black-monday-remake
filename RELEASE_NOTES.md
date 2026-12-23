# Black Monday prototype 0.1.0

## About this build

This is an early Windows desktop prototype of the source-code-defined *Black Monday* game. It supports 2–8 local players sharing one device. Godot 4.8, Windows x86_64, Compatibility renderer.

## How to play

1. Choose the player count, market rolls per player, and trading windows; enter player names and select **Start Match**.
2. During each private trade turn, select an asset, set a whole-share quantity, and use **Buy** or **Sell**. **End Trade Turn** passes the device to the next player.
3. After all players trade, each player resolves their assigned market rolls. Prices move by fixed cents; events can also pay dividends, split holdings, or crash an asset.
4. Repeat for the configured trading windows. Final standings are based on net worth.

Use **Rules** for the complete in-game explanation. **Full History** shows numbered market events with the newest first. The audio, text-size, and motion settings are available in the game UI.

## Saves and settings

- Match save: `user://black_monday_save.json`
- Accessibility/audio settings: `user://black_monday_settings.cfg`
- Godot resolves `user://` to the per-user application data folder on the platform.

## Known limitations

- This is an early prototype; online play and other platforms are not included.
- Equal net worth retains player order and is shown with sequential place numbers, matching the original source behavior; there is no extra tie label.
- Malformed-save recovery was reviewed in an isolated test build. Invalid JSON shows an on-screen error and returns to setup; the production save path was restored after testing.
- Windows is the only exported and manually reviewed platform. A full default match completed in this build, though broader usability and device coverage remain outstanding.

## Assets and credits

The remake brand mark and generated prototype audio cues are project assets. Original game artwork, audio, video, software, and compiled resources are excluded because reuse permission has not been established. See [ASSET_PROVENANCE.md](ASSET_PROVENANCE.md) for the recorded inventory and decisions.

## Build record

- Engine: Godot 4.8 stable
- Export target: Windows x86_64
- Automated rules scenarios: 237 passed, 0 failed
- Exported executable: `build/windows/BlackMonday.exe` (see `RELEASE_CHECKLIST.md` for the current checksum and validation record)
