<!-- export-addons-octowow -->
# Bagnon — OctoWoW Forever

Bagnon replaces the separate bag windows with one window for your bags, one for the bank and one for the guild bank, with search, sorting and a view of what your other characters own.

Target client: OctoWoW Forever (interface 16001).

## How it works

### Modules
| Folder | Role |
|---|---|
| `BagBrother` | Shared core: item cache, frames, sorting, rules, settings |
| `Bagnon` | The inventory window |
| `Bagnon_Bank` | Bank window, loaded only when needed |
| `Bagnon_GuildBank` | Guild bank window, loaded only when needed |
| `Bagnon_Config` | Options menus, loaded only when needed |

### Everyday use
- Your usual bag keys open the single inventory window.
- A search box filters items; bag slots can be shown or hidden.
- **BagBrother** remembers the contents of bags, bank and money for each character, so you can consult them from anywhere or from another character, and item tooltips can show who owns how many.

### Sorting
The sort button reorganises the bags. On OctoWoW the server drops item moves that arrive too quickly, so this version:
- performs **one move at a time**, every 0.3 s;
- gives up after **90 seconds** so it can never loop for ever, and says so in the chat;
- treats a stack the server refuses to merge as full and moves on;
- leaves an item in place when the server keeps refusing to move it, and sorts the others.

Because of that pacing, sorting is slower than on an official server: this is expected.

Separately from sorting, the off-hand item (shield) goes back into the gear bag after a two-handed weapon removed it. This can be turned off in the general options.

## Commands

`/bagnon` or `/bgn`, followed by `bags` (or `inventory`), `bank`, `guild`, `config` (or `options`), `reset` (wipes settings and cached data after confirmation), `version`.

## Installation

1. On GitHub, use **Code → Download ZIP** and unzip it.
2. Copy `Bagnon`, `BagBrother`, `Bagnon_Bank`, `Bagnon_Config`, `Bagnon_GuildBank` into `_forever_\Interface\AddOns` inside your game folder.
3. Restart the game completely (a `/reload` is not enough for new files).

## Credits

Jaliborc (João Cardoso) and Tuller — version 12.1.20.

## Licence

All Rights Reserved, as declared in the `.toc` files.

See [CHANGELOG.md](CHANGELOG.md) for the history of this repository.
