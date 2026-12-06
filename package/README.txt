CursorBeacon for Warhammer 40,000: Dawn of War IV
=================================================
Recolours the game's mouse cursors so they're easy to see. Every cursor keeps
its shape and still changes on hover (attack, move, etc.) - only the colour
changes. Optionally make them bigger or add an outline.

No BepInEx needed, and it works alongside other mods, BepInEx ones included.


INSTALL (double-click)
----------------------
  Windows ..................... Install - Windows.bat
  Linux / Steam Deck .......... Install - Linux & Steam Deck.desktop
                                (or run  files/install.sh  in a terminal)
  macOS (CrossOver / Whisky) .. Install - macOS.command
                                (first time: right-click > Open)
                                Not tested on macOS yet, but it uses the
                                same Wine setup as Linux and should work.
                                Please report how it goes (link below).

The installer finds the game in your Steam libraries on its own. If it can't,
it asks for the folder - or drag the game folder onto the installer.
Close the game before installing.

Linux / Steam Deck / macOS: the installer also tells Proton/Wine to load the
mod for this game only, so no launch options are needed. If the game has never
been started it will ask you to launch it once, or offers this launch option:
    WINEDLLOVERRIDES="version=n,b" %command%


CHANGE THE COLOUR AND OTHER SETTINGS
------------------------------------
Easiest: use the settings editor on the website. Pick your settings, see them
on the cursor, then download CursorBeacon.ini or copy a command for your system
that writes it for you:
    https://barthol0.github.io/cursor-beacon-dow4/

Or by hand:
  1. Close the game.
  2. In Steam, right-click Dawn of War IV > Manage > Browse local files, open
     the folder with DawnOfWar4.exe, then the CursorBeacon folder.
  3. Open CursorBeacon.ini in a text editor and change e.g.
        Color=#00FF66   (any #RRGGBB, or yellow/green/cyan/magenta/pink/red/...)
        Scale=1.5       (bigger cursor, up to 4.0)
        Outline=1       (1-4 px border, colour set by OutlineColor)
     Every setting is explained inside the file.
  4. Save and start the game. Settings are read when the game starts.


TROUBLESHOOTING
---------------
Check  <game folder>/CursorBeacon/CursorBeacon.log
  * No CursorBeacon folder/log at all -> the mod isn't loading
        (Linux/macOS: add the launch option above).
  * "Hooked game window" but no "Recoloured a game cursor" lines
        -> please report it and attach the log (link below).
  * Turn it off without uninstalling: Enabled=0 in CursorBeacon.ini.


UNINSTALL
---------
  Uninstall - Windows.bat / Uninstall - Linux & Steam Deck.desktop /
  Uninstall - macOS.command   (or  files/install.sh --uninstall)


HOW IT WORKS / SAFETY
---------------------
A small version.dll that Windows (and Wine) loads with the game. It forwards all
real version.dll calls to the system copy. Whenever the game shows a cursor, the
mod makes a recoloured copy of that exact cursor and shows it instead. It doesn't
read or change game memory, files or network traffic, so it doesn't affect
gameplay. Source code is in the  source  folder.


BUGS / UPDATES
--------------
  https://github.com/barthol0/cursor-beacon-dow4


LICENSE / DISCLAIMER
--------------------
CursorBeacon's code is released under the MIT License (see LICENSE.txt). It
covers this mod's own code only.

Unofficial, fan-made mod. Not affiliated with, endorsed, sponsored or approved
by Games Workshop Limited, King Art Games or any publisher of Dawn of War IV.
Warhammer, Warhammer 40,000, 40K, Dawn of War, Games Workshop and all associated
names, logos and images are (R), TM and/or (C) Games Workshop Limited, variably
registered around the world, and are used here only to describe what the mod is
for. No challenge to their status is intended. The mod contains no game files or
assets. Use it at your own risk.
