# Subtle Towers (work in progress)

A FINAL FANTASY VII REBIRTH mod that removes or tones down the tall green beams above the remnawave towers, keeping
the towers, their activation and their map icons as they are.

Status: first in-game test done (Epic 1.005). Not released.

## How it works

The beam is a Niagara effect, `/Game/Effect/Resident/Particle/Common/FX_R_Common_Tower_Loop_01`. The build extracts the
game's own package for it, changes a few bytes in place (the same size as the original) and packs it into a `~mods`
container. No game files are stored in this repository: the build reads them from your installed game.

| Variant | What changes |
| --- | --- |
| `nobeam` | Nothing of the looping effect is drawn: no beam and no sparkles. The towers' own green lights stay |
| `faint` | The beam's two colours are scaled to 25 % |

Build: copy `tools/build-config.example.json` to `tools/build-config.local.json`, set the paths, then
`tools\Build-SubtleTowers.ps1 -Mode Build`. Install one variant with `-Mode Install -Variant nobeam`.

An AI (Claude) built this mod.
