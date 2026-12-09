# Balatro DS

A fan port of **[Balatro](https://www.playbalatro.com/)** to the Nintendo DS, running on
[MicroLua DS](https://www.gamebrew.org/wiki/Micro_Lua_DS) 4.7.2.

It is the full game: every deck, stake, Joker, consumable, voucher, tag, Boss Blind and
challenge, with scoring that follows the PC game's own rules.

> This is an unofficial fan project, not affiliated with or endorsed by LocalThunk or
> Playstack. If you enjoy it, please [buy Balatro](https://www.playbalatro.com/). It's
> a wonderful game, and this port only exists because of it.

![Screenshots](docs/screenshots.png)

## Credits

- **[LocalThunk](https://www.playbalatro.com/)**: creator of Balatro. The game design,
  rules, card text and everything that makes Balatro what it is are his work.
  Published by **Playstack**.
- **LouisF**: composer of Balatro's soundtrack, which this port plays.
- **Haynster**: started the Balatro DS port. Their original version (one deck, 15
  Jokers, 12 Boss Blinds, with music) is the foundation this project grew from.
- **mphz**: continued the port to the full game.
- **MicroLua DS** and **µLibrary**: the Lua runtime and graphics library that make
  this possible on DS hardware.

## Features

| Content | Count |
|---|---|
| Jokers | 150 (including the 5 Legendaries) |
| Tarot / Planet / Spectral cards | 22 / 12 / 18 |
| Vouchers | 32 |
| Decks / Stakes | 15 / 8 |
| Boss Blinds | 28 (including the 5 showdown bosses) |
| Skip Tags | 24 |
| Booster packs | 15 |
| Challenges | 20 |
| Poker hands | 12 (including the 3 secret hands) |

- **Real hand detection**: a Pair plus three loose cards scores as a Pair, just like on
  PC. Four Fingers, Shortcut, Smeared Joker, Splash, Wild and Stone cards all work.
- **Same scoring order as PC**: retriggers, held-in-hand effects, editions, Blueprint
  and Brainstorm, and the rest.
- **Layered music**: the music shifts in packs, the shop and Boss Blinds like on PC,
  and slows down on Game Over.
- **Score flames** on the chips and mult bubbles when a hand beats the blind.
- **Original pixel art** for every card, styled to match the port, with a card back
  for every deck and an easy-to-read playing card style (Classic style in Options).
- **Run Info** screen: deck viewer, blinds, hand levels, vouchers and challenge rules.
- **Collection**, stats, and autosave (continue from the blind select or the shop).
- Not included (yet): unlock progression and saving in the middle of a round.

## Installing

You need a DS or DSi with a flashcart (or another way to run homebrew `.nds` files).

1. Download MicroLua DS 4.7.2 from
   [GameBrew](https://www.gamebrew.org/wiki/Micro_Lua_DS) and copy it to your card as
   its instructions describe.
2. Download this repository (green **Code** button, then **Download ZIP**) and unzip it.
3. Copy the project folder into MicroLua's `lua/scripts/` folder on your card.
4. Start MicroLua and choose the folder.

Emulators: DeSmuME has trouble with MicroLua's file access, so a real DS is
recommended.

## Controls (quick reference)

| Where | Buttons |
|---|---|
| Playing a hand | Left/Right move, Up add card, Down clear, **A** play, **Y** discard, L/R sort |
| Your Jokers and consumables | X or SELECT opens the menu; A use, Y sell, L/R reorder |
| Blind select | A play, Y skip (take the tag), X reroll Boss (with the voucher) |
| Shop | **A** buy, B buy & use, Y reroll, **X** next round, SELECT your items |
| Booster pack | Left/Right choose, A take, B skip |
| Anytime in a run | START opens Run Info |

The touch screen works too: tap a card to add it, and tap a played card to remove it.
Full details are in [MANUAL.md](MANUAL.md).

## Troubleshooting

Hold **L + R** and press **SELECT** in game to show memory numbers. If something looks
wrong (missing art, errors), open an issue with a photo of that line. If the game
wrote a `memlog.txt` file next to `index.lua`, attach that too.

## For developers

- `index.lua` is the entry point; game logic is in `src/` and mirrors Balatro's own
  code structure (card areas, the joker context system, poker hand evaluation).
- `tools/` regenerates the game data, the art (`python3 tools/art/build.py .`) and the
  music soundbank (`tools/audio/build_music.py`, using the music files from your own
  copy of Balatro).
- `python3 tests/run_all.py` runs the full test suite: unit tests, thousands of
  simulated runs, long and idle play sessions with memory tracking, and low-memory
  edge cases. It needs `lua5.1` and Python 3.
- The DS is tight on memory: about 4 MB of RAM, and roughly 32 pictures can be loaded
  at once. Pictures are only ever loaded between frames. See the comments in
  `src/render.lua` before adding new art.

## License note

Balatro, its name, rules, card text and music belong to LocalThunk / Playstack. The
pixel art in `sprites/gen/` was made for this port. This project is shared for fans
who own the game; please respect the original creators.
