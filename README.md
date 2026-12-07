# MobSpy

A World of Warcraft: Forever addon for questing: it lists the NPC mobs around you, grouped by
name, and puts the mobs your quests need on top with Questie's objective icon.

## Features

- Nearby mobs from enemy nameplates, your target and mouseover, one row per name with count
  and level range (`Defias Thug ×5 9-11`). A mob that leaves nameplate range stays listed,
  greyed, for 60 seconds; one seen dead goes at once.
- Quest mobs first, marked with the [Questie](https://github.com/Questie/Questie) icon
  (optional dependency; without Questie the list works without quest marks).
- Filter panel: quest mobs only, hostile/neutral, rank (normal, elite, rare, rare elite),
  and per-name *watch* (always on top, sound when it appears) or *hide*. Names can be added
  before you have seen the mob.
- Sound alert when a new quest mob or watched mob appears (throttled, can be turned off).
- Left-click a row to target that mob (out of combat).
- Window style, opacity, scale and title bar can be changed; borderless and transparent works.
- *Hide nameplates* setting: the nameplates stay on for MobSpy but are not drawn (your
  target's stays visible). While it is on, MobSpy turns enemy nameplates back on if the V key
  or another addon switches them off (after the fight, if in combat).
- Window and chat texts in Hungarian (default) or English; the filter panel is English.

## Usage

| Command | |
|---|---|
| `/mobspy` | show or hide the window |
| `/mobspy filter` | open the filter panel |
| `/mobspy nameplates` | turn on enemy nameplates, also for minor mobs (MobSpy needs them; also a button in the settings) |
| `/mobspy debug` | status for bug reports |

The list reaches as far as the client shows nameplates: 60 yards, a larger
`nameplateMaxDistance` makes no difference on this client. Mobs remembered from the last
minute are listed too. MobSpy is
off inside instances.

## Install

Copy this folder to `World of Warcraft\_forever_\Interface\AddOns\mob-spy` (the folder must
be named `mob-spy`).

## Development

Pure logic is unit-tested outside the game with Lua 5.x:

```
bash tests/all.sh lua
```

## License

MIT, see `LICENSE`. The bundled libraries in `Libs/` keep their own licenses: Ace3 and
CallbackHandler-1.0 under `Libs/Ace3-LICENSE.txt`, LibStub in the public domain.

## Credits

Inspired by [Spy](https://www.curseforge.com/wow/addons/spy) (Immolation, Slipjack) and its
WoW: Forever port (Zerka). Bundles [Ace3](https://www.wowace.com/projects/ace3) libraries,
see `Libs/Ace3-LICENSE.txt`.
