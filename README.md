# LibWasThatMe-1.0

[![CI](https://github.com/Langmans/LibWasThatMe-1.0/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/LibWasThatMe-1.0/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20%2816001%29-c79c6e)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](https://github.com/Langmans/LibWasThatMe-1.0/blob/main/LICENSE)

Your target takes a hit. **Was that you?** WoW: Forever tells addons about every hit on a unit, but not whose it was, and
the lines of the combat log are hidden from addons. This library works it out from what the game does tell: when you
swing, when you cast, and **that** a line came.

> [!NOTE]
> **Inspiration:** Lightsworn's Combat Tracker, whose bars react to your own hits. The times come from what the authors of
> Hekili Forever measured and wrote down; there is no code of theirs in here.

## How it knows

| What | Yours when |
|---|---|
| a weapon's hit or miss | it lands when a swing of yours should: a while after it. How long differs from one session to the next, so the library **learns** it from the hits, for each hand |
| what a weapon adds, like a seal or a poison | it comes with the swing, or with its hit |
| a spell's hit, or a heal | it comes at once with a cast of yours, or up to 0.03 seconds before the game says that you cast it |
| a hit or a heal that comes later, like an arrow, a bolt or damage over time | a line of yours comes in the combat log at the same moment |
| anything, while you are not in a group | always |

And it is **not** yours when it is damage on somebody alive you cannot attack, or, in a group, damage of a school your class
does not have: frost from a paladin.

What it cannot do:

- Somebody who hits at the same moment as you slips through.
- Without the combat log (see below) it knows nothing in a group of what comes at a time of its own: spells that fly,
  damage over time, pets and totems. The answer to those is then "can't tell".
- Alone, a stranger who hits the same target counts as you.

It listens to four events, however many addons use it, does nothing per frame and makes no tables during a fight.

### The combat log

No addon can read a line, but which lines come is up to the filter of the Combat Log's window. With **My actions**, the
one the game starts with, only what you did gets through, so that a line comes says enough.

- The library looks at the filter and changes nothing about it. Does it let others through as well? Then the lines prove
  nothing, and it goes by your swings and casts alone.
- The game sends the lines only while that window is open. In a group the library has it send them with the window closed
  too, from the start of a fight, and puts that back once no addon asks any more. Close the window during a fight, and the
  lines are back with the next.
- *My actions* has no lines of your pet. Add your pet to that filter's sources and its hits are yours too.

> [!IMPORTANT]
> That the line comes at the same moment as the hit is what other addons for Forever count on. It has not been measured
> for this library yet.

## Using it

```lua
local hits = LibStub("LibWasThatMe-1.0"):New(function(amount)
    print("That was me:", amount)
end)
hits:Start()

frame:RegisterUnitEvent("UNIT_COMBAT", "target")
frame:SetScript("OnEvent", function(_, _, unit, action, flag, amount, school)
    hits:Hear(unit, action, school, amount)
end)
```

| Call | Does |
|---|---|
| `lib:New(told)` | an asker for your addon. `told` is called for each hit that was yours |
| `hits:Hear(unit, action, school, ...)` | asks about something from `UNIT_COMBAT`. All after `school` goes to `told` |
| `hits:Start()` / `hits:Stop()` | listens to your swings, your casts and the combat log, or no longer |

`Hear` answers `true` (yours, and `told` has been called), `false` (not yours) or `nil` (can't tell). After `nil`, `told`
can still be called a moment later, when the cast or the line comes after its hit.

- Call it for **every** hit on the target, also those you do nothing with: it learns from them.
- Pass the values as the game gives them. Hidden ones ("secret values") are fine, also in what goes to `told`.

## Embedding

In `.pkgmeta`:

```yaml
externals:
  Libs/LibWasThatMe-1.0:
    url: https://github.com/Langmans/LibWasThatMe-1.0.git
    tag: 3
```

and include `Libs\LibWasThatMe-1.0\lib.xml` after LibStub. The `.toc` also lets it
load on its own, from the AddOns folder.

## Versions

The major version is in the name: a change that breaks the API becomes
`LibWasThatMe-2.0`. Within it, `MINOR` (in `LibWasThatMe-1.0.lua`) goes up by one
with every new feature, and a release's tag is the MINOR it ships; CI fails on
another.

## Development

busted and luacov on Lua 5.1, StyLua, WoW Lua LS, all through
`lua tests/check.lua` (`tests\setup-lua.ps1` builds the tools on Windows). Line
and type coverage are held at 100%.

## License

MIT, see [LICENSE](https://github.com/Langmans/LibWasThatMe-1.0/blob/main/LICENSE).
