# Subtle Towers

A FINAL FANTASY VII REBIRTH mod that removes the tall green beams above the remnawave towers. The towers and their own green
lights stay, and so do activation, the map icons and the intel the towers unlock.

A player asked for this mod. We made it for them.

| Without the mod | With the mod |
| --- | --- |
| A bright teal column rises from the top of each activated tower, with sparkles around it | The tower top against the sky |

Version 1.0.0, for game version 1.005. Tested on the Epic copy. The Steam copy's effect file is byte-identical, so the same
files apply. No UE4SS needed.

Download it from [Nexus Mods](https://www.nexusmods.com/finalfantasy7rebirth/mods/2589). [The video](https://www.youtube.com/watch?v=G3hlbA3zliw)
shows it in game, then explains how it was built.

## Install

Extract the zip into the game folder (the one that holds `End`), so the three files land in
`End\Content\Paks\~mods\`. Create the `~mods` folder if you don't have one. To uninstall, delete the three
`SubtleTowers_Nobeam_P` files.

It replaces one effect file, so it works alongside other mods unless they change the same file.

## How it works

The beam is one Niagara effect, `FX_R_Common_Tower_Loop_01`. The mod is the game's own copy of it with the renderer
references of its three emitters set to null, so they draw nothing. The details and our test results are in [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md), and the story of the build,
dead ends included, in [docs/HOW-WE-BUILT-IT.md](docs/HOW-WE-BUILT-IT.md).

## Build

No game files are stored here: the build reads the effect from your installed game. You need
[retoc](https://github.com/trumank/retoc), UnrealReZen and Python 3.

1. Copy `tools/build-config.example.json` to `tools/build-config.local.json` and set the paths.
2. `tools\Build-SubtleTowers.ps1 -Mode Build` builds every variant into `BuildRoot`.
3. `tools\Build-SubtleTowers.ps1 -Mode Install -Variant nobeam` installs the released one.

The build also makes `faint`, with the beam's colours at 25 %. We didn't release it because in game it looked almost the
same as the unmodified beam.

## Credits

An AI (Claude, by Anthropic) built this mod: the research, the patch tool, the build and the in-game tests. MIT licence.
