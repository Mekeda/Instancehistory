# InstanceHistory

An hourly instance lockout tracker, full dungeon run logger, and reset announcer built for **World of Warcraft: Forever** (`Interface: 16001`).

Disclaimer: I do not sell/paywall the addon, I made it for personal use primarily and utilize the signature ElvUI style to unify my UI aesthetic.

## Features

* **5-Instance Hourly Lockout Bar:** Tracks dungeon and raid entries over a rolling 1-hour window with a visual progress bar, per-entry tick markers, and a live countdown to your oldest expiring lock.
* **Lockout Cap Warnings:** Prints a chat warning when you enter your 4th instance in an hour (`4/5`) and when you hit the hourly cap (`5/5`).
* **Full Dungeon History Window (`/ih history`):**
  * Displays run `#` (click to toggle ascending/descending sort), **Instance**, class-colored **Character** with level, **Entered** timestamp, live/final **Duration**, and **Lock Status** (`Locked` / `Expired`).
  * Draggable, resizable, and lockable ElvUI-styled window with mouseover tooltips, a current-character filter, and Shift-Click log clearing.
* **Cross-Character & Solo Alt-Swap Reset Detection:** Persists instance reset timestamps across logouts and character swaps so solo farms reset via an alt in the same group register cleanly as new runs when logging back in. Automatically rolls back failed reset attempts.
* **Party / Raid Reset Announcer:** Automatically announces successful (and optionally failed) instance resets to Party, Raid, or Instance chat and syncs reset events across group members using the addon.
* **Minimap Button:** Draggable minimap button supporting round and square minimaps, displaying a color-coded active lock badge (green `< 4`, yellow at `4`, red at `5`) and a hover tooltip listing current locks.
  * **Left-Click:** Toggle Full Dungeon History window
  * **Right-Click:** Open Options panel
  * **Drag:** Reposition around the minimap
* **Customizable UI & Media:** ElvUI-styled options panel integrated into Blizzard Settings (`Settings -> AddOns -> InstanceHistory`) with `LibSharedMedia-3.0` support for custom fonts and bar textures, dynamic class color or custom accent color picking, bar dimensions, scale, and visibility filters.
* **WoW: Forever (16001) Safe:** Built with `issecretvalue` / `canaccessvalue` guards to prevent dungeon taint/secret-string Lua errors, and uses reusable tables to avoid garbage collection spikes during live updates.

## Installation

1. Download the latest release or clone this repository:
   ```bash
   git clone [https://github.com/mekeda/instancehistory.git](https://github.com/mekeda/instancehistory.git)
