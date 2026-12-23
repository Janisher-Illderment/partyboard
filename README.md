# partyboard

An Ashita 4.3 addon for Final Fantasy XI that shows the party yells you receive as a board. It only reads.

> **Not approved for HorizonXI yet.** HorizonXI only allows the addons on its [official list](https://horizonxi.com/addons).
> Do not load partyboard there until it is on that list.

![Groups looking for members](docs/images/01-board-in-game.png)

*Local LandSandBoat test server, with simulated yells and invented names.*

## What it does

- **Groups** and **Players**: lists the party yells your client receives, with category, content, level, slots, jobs, player, zone and age.
  Trade and teleport yells are left out.
- One listing per player. A newer yell replaces the older one, and a full group (`6/6`, or "pt full") leaves the board.
- Listings turn grey as they get older and go away after 20 minutes. You can change that time.
- Hover a row to read the original yell.
- Filters by category, level and text. The text filter searches the yell and what the row shows.
- **Settings**: listing duration, opacity, style, font and font size.

| | |
|---|---|
| Players looking for a party | ![Players](docs/images/03-players.png) |
| The original yell | ![Original yell](docs/images/04-original-yell.png) |
| Old listings turn grey | ![Ageing](docs/images/07-ageing-and-full-group.png) |
| Settings | ![Settings](docs/images/08-settings.png) |
| Styles | ![Styles](docs/images/09-styles.png) |

## What it does not do

- **It never sends anything.** There is no code that sends a yell, a tell or any other command. To answer a listing, you type the `/tell` yourself.
- It does not block, change or create packets.
- It makes no network connections, and keeps no chat history. The board lives in memory and is lost when the addon unloads.

## Install

1. Copy the `addon/partyboard` folder into the `addons` folder of your Ashita installation.
2. In game, type `/addon load partyboard`.
3. Type `/pb` or `/partyboard` to open or close the window.

## A clear way to write a yell

partyboard reads normal yells, such as `mnk 22 lfg qufim`. It uses simple word rules, so it can miss a yell or put it in the wrong
category. What it cannot find stays empty.

If you type your yell like this, everybody can read it and partyboard reads it exactly:

```text
[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK
[LFG] XP | Qufim | Lv22 | MNK/WAR
```

`LFM` is a group looking for members and `LFG` is a player looking for a party. `4/6` means 4 members out of 6. Level, slots and
jobs are optional, and the level is written `Lv22` or `Lv22-24`. Categories: `XP`, `Missions`, `BCNM`, `Endgame` and `Other`.

## Limits

- Yells only arrive while you are in a city.
- Your own yells are not listed, because the server does not send them back to you (seen on a local LandSandBoat server).
- Slots are the ones the leader wrote. They can be out of date.

## Tests

With Lua 5.4, from the root of the repository:

```text
lua tests/run.lua
```

One of the tests checks that the code uses none of Ashita's functions for sending commands, packets or text.

`docs/images` has captures from a local LandSandBoat server. The yells in `tests/corpus` are real public yells, stored without player names.

## Licence

MIT. See `LICENSE`.
