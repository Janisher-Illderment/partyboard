# partyboard

An Ashita 4.3 addon for Final Fantasy XI that turns party yells into a board, and helps you write your own.

> **Not approved for HorizonXI yet.** HorizonXI only allows the addons on its [official list](https://horizonxi.com/addons).
> Do not load partyboard there until it is on that list.

![Groups looking for members](docs/images/01-groups.png)

*Local LandSandBoat test server, with simulated yells and invented names.*

## What it does

- **Groups** and **Players**: lists the party yells your client receives, with category, content, level, slots, jobs, player, zone and age.
  Trade and teleport yells are left out.
- One listing per player. A newer yell replaces the older one, and a full group (`6/6`) leaves the board.
- Listings turn grey as they get older and go away after 20 minutes. You can change that time.
- Hover a row to read the original yell. Click it to prepare a `/tell` that you can edit before sending.
- **Post**: a form that writes a readable yell and sends it once when you click **Send yell**.
- **Settings**: listing duration, wait between yells, opacity, style, font and font size.

## What it does not do

- It never sends anything by itself: no repeats, no replies, no invites. The only commands it sends are `/yell` and `/tell`, one per click.
- It does not block or change packets.
- It makes no network connections, and keeps no chat history. The board lives in memory and is lost when the addon unloads.

## Install

1. Copy the `addon/partyboard` folder into the `addons` folder of your Ashita installation.
2. In game, type `/addon load partyboard`.
3. Type `/pb` or `/partyboard` to open or close the window.

## Yell format

The form writes yells that are easy to read without the addon:

```text
[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK
[LFG] XP | Qufim | Lv22 | MNK/WAR
```

`LFM` is a group looking for members and `LFG` is a player looking for a party. `4/6` means 4 members out of 6. Level, slots and
jobs are optional. Categories: `XP`, `Missions`, `BCNM`, `Endgame` and `Other`. A yell can have up to 120 bytes.

partyboard also reads normal yells, such as `mnk 22 lfg qufim`. It uses simple word rules, so it can miss a yell or put it in
the wrong category. What it cannot find stays empty.

## Limits

- Yells only arrive while you are in a city.
- Slots are the ones the leader wrote. They can be out of date.
- The wait between yells is counted on your PC. It also starts when the server rejects a yell.
- The form and the tell box only accept plain English characters.

## Tests

With Lua 5.4, from the root of the repository:

```text
lua tests/run.lua
```

`docs/images` has captures from a local LandSandBoat server. The yells in `tests/corpus` are real public yells, stored without player names.

## Licence

MIT. See `LICENSE`.
