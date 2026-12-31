# Changelog

## 2026-12-31

- Sorting: when the server refuses the same move 4 times over at least 1 second, the item is left in place and the others are still sorted. Before, the same move was repeated until the 90-second limit.
- Sorting: a chat message now says when the 90-second limit was reached.
- Loading no longer fails when the client gives no surname for the character.
- New general option to turn off storing the off-hand item replaced by a two-handed weapon (on by default, as before).
- Removed the `vault` command and key binding: the Void Storage module is not part of this repository.
- "Hardcore" is now spelled correctly in character names. The saved data key is unchanged.

## 2026-12-26

- Bank sorting: "Server Sorting" is now off by default (`Bagnon/src/defaults.lua`), so the bank is sorted like the inventory, one move every 0.3 s. It can still be turned on by right-clicking the sort button.

## 2026-12-25 — OctoWoW Forever adjustments and import

### Changed
- Sorting (`BagBrother/core/api/sorting.lua`) moves one item at a time (every 0.3 s) because the server abandons moves sent too fast.
- Sorting stops after 90 seconds to rule out endless loops.
- Stacks the server refuses to merge are treated as full.
- The shield removed by equipping a two-handed weapon goes back to the gear bag.

### Repository
- Backup files are not part of the repository.
- Added an English README describing how the addon works.
