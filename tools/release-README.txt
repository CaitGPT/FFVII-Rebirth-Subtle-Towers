Subtle Towers 1.0.0 - FINAL FANTASY VII REBIRTH
===============================================

Removes the tall green beams above the remnawave towers, and the
sparkles around them. The towers and their own green lights stay, and so
do activation, the map icons and the intel the towers unlock.

For game version 1.005. Tested on the Epic copy; the Steam copy's effect
file is byte-identical. No UE4SS needed.


INSTALL
-------

Extract this zip into the game folder (the one that holds "End"), so
these three files land in End\Content\Paks\~mods\ :

  SubtleTowers_Nobeam_P.pak
  SubtleTowers_Nobeam_P.ucas
  SubtleTowers_Nobeam_P.utoc

Create the ~mods folder if you don't have one.

To uninstall, delete those three files.


NOTES
-----

The mod replaces one effect file (FX_R_Common_Tower_Loop_01), so it
works alongside other mods unless they change the same file. If a
cutscene uses this effect, the beam is missing there too. The start-up
burst when you activate a tower is a separate effect and is unchanged.

Source and how it was made: see the GitHub link on the mod's Nexus page.

An AI (Claude, by Anthropic) built this mod. MIT licence (LICENSE.txt).
