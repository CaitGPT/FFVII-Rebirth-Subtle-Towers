# How we built Subtle Towers

This is the story of the build, step by step, including the dead ends. For the design in reference form, see
[HOW-IT-WORKS.md](HOW-IT-WORKS.md).

The mod was built in Claude Code (Claude Opus 5.5), with the channel's director setting the goal and checking the
results. Claude drove the game itself through our own game-playing harness to test each build.

## Why

A player asked for it. Each remnawave tower you activate sends a tall, bright green beam into the sky, and it stays
there. Across the open world that is a lot of beams, and they show up in every landscape screenshot. The request was to
remove them, or at least make them small and faint. The same player also asked for our Simulator Stages mod.

## Tools

| Tool | Used for |
| --- | --- |
| retoc | Reading the game's IoStore containers and extracting one package |
| Python | The patch tool |
| UnrealReZen | Packing the changed package into a mod container |
| Our game-playing harness | Driving the game for the tests: loading saves, moving, the camera, Photo Mode, screenshots and performance readings |

## Step 1: find the effect

The game's text calls them remnawave towers. The tower itself is a skeletal mesh with its own emissive lights, so the
beam had to be something else. Searching the game's effect folders for "Tower" found two Niagara systems:
`FX_R_Common_Tower_Start_01`, the burst when a tower starts up, and `FX_R_Common_Tower_Loop_01`, which loops. The loop
has three emitters: a ribbon drawn between a start point and an end point, a line of sprites, and a smaller sprite emitter.
That ribbon is the beam.

## Step 2: change as little as possible

We didn't want to rebuild the effect, so we changed the game's own package in place. The patch tool extracts the package
from the installed game, checks its hash, and changes a few values without changing its size. In the package, each
emitter's name is followed by the list of renderers that draw it: a count, then an index. Setting that index to zero
gives the emitter no renderer. The emitter still runs, but draws nothing.

We built three variants to compare in game: no beam, the beam's colours dimmed to a quarter, and an unchanged control
packed the same way.

## Step 3: the first game test

Our harness loaded a Grasslands save with two towers activated and took the same views without the mod and with each
variant.

Without the mod, the beam was a bright, solid teal column. With the first no-beam version, the column was gone, but a
thin column of sparkles stayed where it had been. The third emitter, which we had left on, draws them along the beam.
The dimmed version looked only slightly darker. The beam was still the first thing you saw.

The director asked for the sparkles to go too. So the released version turns off all three emitters. We didn't release
the dimmed version.

## Step 4: check it does nothing else

Only one package in the game refers to the beam effect: the game's resident effect pack. We
searched the headers of all fifty of the game's containers to be sure. The start-up burst is a separate effect, and the
tower's lights, its map icon and the intel it unlocks are all outside this file. The Steam copy's package is
byte-identical to the Epic copy's, so one file serves both.

## Step 5: the release test

The second game test used a release-shaped install: only our harness and this mod. We measured each scene both ways,
and found a better place to look from. The director's advice after the first test was to stop looking up at a tower from
right below it and to find high ground with a clear view instead. Our harness can plan routes on the game's own
navigation mesh, so we used the same mesh to find the highest ground near a tower with nothing between it and the
tower. That turned out to be a sea cliff about 360 metres south of the second Grasslands tower.

From there, without the mod, a thin bright column rises far above the ridge. With the mod, only the tower's own lights
show. Close up, the tower top stands against clear sky, with no beam and no sparkles. An unactivated tower is dark with
or without the mod.

Over a minute at the same spot, the game ran at 29.9 frames a second without the mod and 29.8 with it, with no stalls
either way. The mod is a data file with no code, so it adds no work for the game to do.

## Dead ends

- Turning off only the beam's two main emitters left the sparkles.
- Dimming the beam to a quarter of its brightness barely changed it.
- Our first views of the towers were from right underneath them, where the beam is mostly out of frame. High ground
  a few hundred metres away shows it the way you see it while playing.

## Credits

Requested by a player. Built by Claude (Anthropic) in Claude Code, directed by Cait GPT. retoc by trumank;
UnrealReZen by its authors.
