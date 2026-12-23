# Legacy asset and provenance inventory

## Decision for the remake

No artwork, sound, video, icon, or compiled resource from `Original Game` is currently approved for redistribution in the remake. The files are retained as local historical references. Reuse requires a documented permission or license from the current rights holder. Naming, authorship notes, and possession of the files do not establish reuse rights.

## Inventory

| Material | Workspace location and count | Notes | Current decision |
| --- | --- | --- | --- |
| Legacy metafiles | `Original Game/compiled/*.emf` (520 files) | Mostly category and price-state graphics, inferred from filenames such as `gold*.emf`, `trans*.emf`, `real*.emf`, and `roll*.emf`. Exact use can be mapped later if useful. | Reference only; no reuse cleared. |
| Legacy raster images | `Original Game/pics/` (7 files: 3 JPG, 4 GIF) | `cash.jpg`, `gamblers06.jpg`, `tse.jpg`, `stockmarketupdate.gif`, `stockmkt.gif`, `stockupdater.gif`, `sunmoonstock.gif`. The folder and names do not establish authorship or license. | Reference only; no reuse cleared. |
| Legacy audio | `Original Game/compiled/` and `Original Game/source/` (4 WAV names in each location) | `crash.wav`, `diceroll.wav`, `FALLEN.WAV`, `JAMESBRN.WAV`; the source and compiled copies have matching sizes. | Reference only; no reuse cleared. The remake uses generated prototype cues. |
| Legacy video | `stocktick.mov` in both `Original Game/compiled/` and `Original Game/source/` | The two copies have matching sizes. | Reference only; no reuse cleared. |
| Legacy icon | `Original Game/compiled/blackmonday.ico` | Icon embedded/used by the old program. | Reference only; no reuse cleared. |
| Legacy software and data | `Original Game/compiled/`, `install_files/`, and `Registration Generator/` | Includes executables, installer components, registration-generator files, data, and project resources. These are not remake assets. | Do not package or redistribute with the remake. |
| Legacy help text | `Original Game/compiled/help.txt` and `Original Game/source/help.txt` | Includes game instructions and a creator/vendor attribution. It does not state a license for the included media. | Rules reference only; use rewritten text based on verified source rules. |
| Remake brand mark | `Modern Remake/GoDot/black-monday/assets/brand/ticker_mark.svg` | Original vector mark created for this remake. | In use in the remake. |
| Godot project icon | `Modern Remake/GoDot/black-monday/assets/brand/ticker_mark.svg` | Remake brand mark created in-house and documented above. Configured as the Godot project/application icon. | Project-owned remake asset; approved for use in the remake. The original template `icon.svg` remains unused. |

## Evidence and remaining questions

- The legacy help text identifies the original game's creator and vendor, but provides no clear license or permission for reuse of the bundled media.
- No asset license, release, rights transfer, or written permission was found in the inspected workspace.
- The legacy folder contains duplicate source/compiled copies of the WAV and MOV media. A duplicate is not independent licensing evidence.
- Before using legacy artwork or media in a public build, obtain and retain permission covering the specific assets and intended distribution. If that is unavailable, create replacement artwork and audio in-house or obtain assets with a clear compatible license.

## Remake asset policy

Keep legacy material out of the Godot project and release packages unless a specific asset has documented clearance. Record any newly commissioned or third-party assets here with creator, source, license/permission, allowed uses, and attribution requirements.
