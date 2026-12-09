# Balatro DS - Manual (V5.21)

A port of Balatro (by LocalThunk) to the Nintendo DS using MicroLua 4.7.2.
DS port by mphz. Builds on an earlier DS port by Haynster, expanded from
1 deck / 15 Jokers / 12 Boss Blinds to the full game.

## What's in the game now

| Content | Count | Notes |
|---|---|---|
| Jokers | 150 | all Common/Uncommon/Rare + 5 Legendaries (via The Soul) |
| Tarot cards | 22 | |
| Planet cards | 12 | incl. Planet X / Ceres / Eris (unlock after playing their hand) |
| Spectral cards | 18 | incl. The Soul and Black Hole |
| Vouchers | 32 | all 16 base + upgraded tiers |
| Decks | 15 | Red ... Erratic |
| Stakes | 8 | White ... Gold (Eternal / Perishable / Rental stickers) |
| Boss Blinds | 28 | 23 bosses + 5 showdown (Finisher) bosses on ante 8, 16, ... |
| Skip Tags | 24 | |
| Booster packs | 15 | Arcana, Celestial, Spectral, Standard, Buffoon (normal/jumbo/mega) |
| Enhancements / Editions / Seals | 8 / 4 / 4 | |
| Poker hands | 12 | incl. Five of a Kind, Flush House, Flush Five |
| Challenges | 20 | The Omelette ... Jokerless, all rules / bans / custom decks |

Also: hand levels, scoring order identical to the PC game (retriggers,
held-in-hand effects, editions, Blueprint/Brainstorm, Baseball Card,
Observatory), interest, rerolls, selling, Joker reordering, endless mode
after ante 8, and the 3 secret hands.

Hand detection works on any selection: a Pair plus 3 other cards scores
as a Pair (only the paired cards score; the rest are kickers), exactly
like the PC game. Four Fingers, Shortcut, Smeared Joker, Splash, Wild
and Stone cards are all handled.

## How to install
1. Get MicroLua from https://www.gamebrew.org/wiki/Micro_Lua_DS
2. Put this folder into `lua/scripts/`
3. DeSmuME: Config > Slot 2 (GBA Slot) > "Flash Card Device", folder =
   the folder with `MicroLua 4.7.2.nds`.

## Controls

**Playing a hand**
- Left/Right: move cursor over your hand. Up: add card to the play row (max 5)
- Down: clear the play row. B: remove the last card from the play row
- A: play hand. Y: discard the play row
- L / R: sort by rank / suit
- X or SELECT: Joker/consumable menu (see below)
- START: Run Info (see below)
- Stylus: tap a card in hand to add it, tap a played card to remove it
- Hold A or B during scoring to speed it up
- The order of the play row is the play order (matters for Hanging Chad / Photograph)

**Joker/consumable menu** (top screen, cursor highlights the item)
- Left/Right: choose Joker or consumable
- A: use consumable (Tarots use the cards in your play row as targets)
- Y: sell. L / R: move the selected Joker left/right
- B / X / SELECT: back

**Blind select**: A play blind, Y skip blind (get the Tag), X reroll
Boss (needs Director's Cut / Retcon).

**Shop**: D-pad moves (top row = cards, bottom row = voucher + packs),
A buy / redeem / open, B buy & use (consumables), Y reroll,
X next round, SELECT sell/use your items.

**Booster pack**: Left/Right choose, A take the card, B skip.
Arcana/Spectral packs deal your hand: Up/Down switch to the hand row,
A selects target cards, then go back up and pick the Tarot.

**Run Info** (START at any time during a run; L/R switches tabs, B or START closes)
- Hands: level, chips x mult and times played for every poker hand
- Blinds: this ante's Small / Big / Boss Blind with score needed, reward,
  skip tag and the Boss effect, plus what's up next
- Vouchers: every voucher you've redeemed (select one to read it)
- Deck: your whole deck laid out by suit. D-pad picks a card to see its
  enhancement / edition / seal / bonus chips and where it is (draw pile,
  hand, played). Y switches between full deck and cards remaining in the
  draw pile. Top screen shows counts per rank and suit
- Options: game speed, abandon run, your stats

**Title**: Continue (if a run is saved) / New Run / Challenges /
Collection / Options & Stats; START quits.

**Challenges**: Up/Down (Left/Right jumps a column) to choose, the top
screen shows the rules, starting Jokers, deck and banned cards (L/R
scrolls long lists), A starts. Completed challenges get a `*`. During a
challenge run, Run Info has an extra Rules tab. **Deck select**: Left/Right deck, Up/Down
stake, A start. **Collection**: browse every Joker, Tarot, Planet,
Spectral, Voucher, Pack, Deck, Tag, Blind and card modifier; L/R
changes category.

## Saving
The run is saved automatically at the blind select screen and in the
shop (`save.dat` next to `index.lua`); choose Continue on the title
screen. Like the PC game, quitting in the middle of a round resumes from
the last save point. Stats, game speed and the best stake won with each
deck are kept in `profile.dat`.

## Graphics
Every Joker, Tarot, Planet, Spectral, Voucher and booster pack now has
its own sprite (`sprites/gen/`). The 15 original port Jokers keep their
art; the other 135 Jokers and all consumables/vouchers/packs are new
original pixel art in the same style: an icon of the card's idea on a
tinted panel (Joker tint = rarity: blue Common, green Uncommon, red Rare,
purple Legendary; Tarots purple, Planets cyan, Spectrals blue, Vouchers
orange) with a 3-letter label.

Sprites are separate small files loaded only while that card is on
screen (at most 22 cached, since the DS can only hold about 32 pictures at once).

Editions: Foil = light-blue diagonal shine, Holographic = pink scanlines,
Polychrome = rainbow bands, Negative = inverted colours (also for
playing cards). Stickers are small badges on top of the card:
gold = Eternal, blue = Perishable, red = Rental.

Playing cards come in two styles (Options > Card style): **Easy read**
(default: big bold rank and suit in the corner, one large suit in the middle,
so you can read a card even when the hand overlaps) and **Classic** (the
original pip cards). Art: `tools/art/cards.py`.

Every deck has its own card back (styled after the PC game's backs), used
for the draw pile, face-down cards, deck select and the collection. The
challenge deck uses the maze back. Art: `tools/art/backs.py`.

Playing-card markers: coloured border = enhancement, small square
top-right = seal, red line = debuffed.

To change or add art: edit the icon's function in `tools/art/` and run
`python3 tools/art/build.py .` from the game folder (needs Python 3 +
Pillow). It rewrites `sprites/gen/` and `src/sprite_list.lua`.

## Project structure
- `index.lua` - loads everything, sprites, music, main loop
- `src/music.lua` - layered music (Balatro's five synced tracks)
- `src/data_gen.lua` - every Joker/Tarot/Planet/Spectral/Voucher/Deck/
  Pack/Tag/Blind/Stake with its exact numbers and text, generated from
  the PC game's own `game.lua` and `localization/en-us.lua` by
  `tools/dump.lua` (run it on your own copy of the game's source)
- `src/challenges_gen.lua` - the 20 challenges, generated from the
  game's `challenges.lua` by `tools/dump_challenges.lua`
- `src/core.lua` - game state, card objects, shop pools, editions
- `src/poker.lua` - poker hand evaluation
- `src/jokers.lua` - every Joker's effect
- `src/consumables.lua` - Tarot/Planet/Spectral effects
- `src/blind.lua` - Boss Blind effects
- `src/flow.lua` - rounds, scoring, discards, cash out, shop, packs, tags
- `src/describe.lua` - fills in description text
- `src/save.lua` - save/continue and the profile
- `src/menus.lua` - title menu, Run Info tabs, deck viewer, Collection, Options
- `src/render.lua`, `src/ui.lua` - drawing, screens, controls

The game logic files never draw anything, so they can be run and tested
on a PC with plain Lua 5.1.

## Tests (on a PC, needs `lua5.1`)
```
lua5.1 tests/scoring_test.lua        # exact scores vs. hand-checked Balatro results
lua5.1 tests/logic_fuzz.lua 2000 1   # 2000 random full runs, checks for crashes/invariants
lua5.1 tests/ui_fuzz.lua 30000 1     # runs index.lua on a fake MicroLua with random buttons
lua5.1 tests/ui_fuzz.lua 40000 1 easy mem   # memory: leak check, VRAM use, simulated lid closes
lua5.1 tests/ui_fuzz.lua 30000 1 easy mem 600   # same, with VRAM nearly full
lua5.1 tests/describe_test.lua       # every item description resolves
lua5.1 tests/save_test.lua           # save -> load round trips keep the game identical
lua5.1 tests/challenge_test.lua      # every challenge's setup + random runs with its rules
lua5.1 tests/music_test.lua          # music layer choice, crossfade speed, game-over slowdown
python3 tests/run_all.py             # everything: 35 jobs incl. long, idle and low-memory runs
```

## Sound
The music works like the PC game: all five Balatro music layers play in sync
and the game blends between them. Booster packs, Celestial packs, the shop and
Boss Blinds each get their own layer, and the music slows down on Game Over
(`src/music.lua`; see `soundbanks_src/README.md` to rebuild the bank).
No sound effects yet.

Memory: hold L + R and press SELECT in game to show memory numbers (Lua heap,
free VRAM, cached images, failed loads, and D/ND = whether freeing an image
really gives its VRAM back on this system, tested at boot). If an image ever
fails to load, the game writes the details to `memlog.txt` next to
`index.lua`; please send that file along with any report.

## Not done yet
- Unlock progression (everything is unlocked from the start; the best
  stake you've won with each deck is tracked and shown)
- Saving in the middle of a round
- Sound effects
