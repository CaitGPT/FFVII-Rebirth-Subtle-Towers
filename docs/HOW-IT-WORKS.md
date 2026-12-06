# How it works

## The effect

The tall green beam above an activated remnawave tower is one Niagara effect,
`/Game/Effect/Resident/Particle/Common/FX_R_Common_Tower_Loop_01`. Its package is in `pakchunk3` (chunk
`0cc47bbdf3cd3b0800000002`, 84,566 bytes) and is byte-identical on the Epic and Steam copies of 1.005
(SHA-256 `a8a87d65…6f64`). It has three emitters:

| Emitter | Renderer | What it draws |
| --- | --- | --- |
| `Line_Main` | ribbon, from `BeamStart` to `BeamEnd` | the beam column |
| `Line005` | sprites along a line | more of the column |
| `Point_VF` | sprites, spawned from `Line_Main`'s particles | the sparkles around the beam |

The burst when a tower starts up is a separate effect, `FX_R_Common_Tower_Start_01`, which the mod doesn't touch. The tower
model, its green lights, the terminal, the map icons and the intel the tower unlocks are all outside this effect.

Only one package imports the beam effect: the resident effect pack, `/Game/Effect/Resident/Build/Resident_Effect__Pack`
(we searched the container headers of all 50 of the game's containers). The game reaches it by name through that pack.

## The change

`tools/patch_tower_fx.py` takes the game's own package (extracted with `retoc`) and sets each emitter's renderer
reference to null. In the package an emitter's name is followed by its renderer list: a count of 1 and the export index
of the renderer. The patch finds that sequence for each emitter (it must match exactly once) and writes 0 over the index:
3 changed values, and the package keeps its size. With no renderer, the emitter still runs but draws nothing.
The patched package is packed into an IoStore container for `~mods` with UnrealReZen.

No game files are in this repository. The build reads the package from your installed game and checks its hash first.

## What we observed

Tested on the Epic copy of 1.005 on 2026-12-06, in two game sessions, with a save from the Grasslands where
towers 1 and 2 are activated. The frames are from our harness's captures.

- With the mod, the beam column and the sparkles are gone, close up (about 50 m from tower 2) and from 364 m away on
  high ground. The tower's own green lights look the same as without the mod.
- An unactivated tower (Grasslands tower 4) is dark with or without the mod: it has no beam to remove.
- The map's tower icons are the same with and without the mod.
- Performance, same save and spot, 60 s each, with only our test harness installed:

  | | Without the mod | With the mod |
  | --- | --- | --- |
  | fps | 29.93 | 29.84 |
  | Game-thread stalls over 50 ms | 0 | 0 |
  | OBS frames skipped | 0.1 % | 0.0 % |

  The mod adds no code, so it has no game-thread cost. The GPU was at its limit in both runs (the laptop we test on);
  the fps difference is within noise.

Not tested: activating a tower with the mod installed (the start-up burst is a separate effect and is unchanged),
night, the Steam copy in game (its package is identical), and towers outside the Grasslands (they use the same effect).
If a cutscene uses this effect, the beam will be missing there too.

## Dead ends

- Nulling only `Line_Main` and `Line005` (our first version): the beam went, but a column of sparkles (`Point_VF`)
  stayed where it had been.
- Dimming the beam's two colour tables to 25 % (`faint`, still in the build script): in game it looked only slightly
  darker, and the beam stayed prominent. We didn't release it.
