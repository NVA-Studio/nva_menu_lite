# NVA Menu Lite

A player menu for FiveM, written in Lua and drawn entirely with **nva_lib**:
your own clean NUI instead of GTA's menu style. It brings the vMenu feature set
(spawning and tuning cars, weapons, peds, MP characters, saved everything, time and weather) with its
own permission system, and leaves moderation to EasyAdmin.

> **Requires [nva_lib](https://nva-studio.store/products/lib-ui-library)**. It is free on the NVA Studio store. nva_menu_lite does not draw anything itself; start `nva_lib` first.

## Why is it free?

NVA Menu Lite is built on [vMenu](https://github.com/TomGrobbe/vMenu) and [vMenu-lua](https://github.com/normal88/vMenu-lua),
which are free community projects. So Lite is free and open source too, and it stays that way.

**NVA Menu+** is a separate menu we wrote ourselves, for servers that want inventory, item, money, and job tools.

| | Lite | Menu+ |
|---|---|---|
| Price | Free | $9.99 |
| Code | Open source | Escrowed, config and bridge open |
| Vehicles, weapons, outfits, characters, noclip | Yes | Yes |
| Teleport to, bring, and spectate players | Yes | Yes |
| Weather and time | Yes | Yes |
| Open player inventories, give and take items | No | Yes |
| Give money, set jobs and gangs | No | Yes |
| Autopilot, teleport spots, and your own buttons | No | Yes |
| Finds your server admins by itself | No | Yes |
| Discord log for staff actions | No | Yes |

## At a glance

| | |
|---|---|
| Root sections | **8**: Online Players, Player & Ped, Weapon Options, Vehicles, Personal Vehicle, World & Weather, Misc Options, Misc Settings |
| Menus | **80**, counted by walking the whole menu tree |
| Permission entries (`Config.Features`) | **79**, each one ACE and/or Discord based |
| vMenu permission names understood | **134**, so an existing vMenu `permissions.cfg` can keep working |
| Lua | **~20,000 lines** in 48 files, based on vMenu-lua (see `nva_menu_lite/CREDITS.md`) |

## Features

**Online Players** (staff by default): spectate (txAdmin style, your character is hidden and comes back
where it was), teleport to a player, teleport into their vehicle, bring them to you, GPS route to them.

**Player & Ped**
- Player options: god mode, invisible, unlimited stamina, super jump, fast run and swim, no ragdoll,
  heal and armour, clean and dry, wanted level, scenarios and more.
- Change ped, change clothes and props, saved peds (spawn, clone, rename, replace, delete).
- MP character creator: parents, face shape, hair and colours, overlays and makeup, tattoos, clothes, props;
  saved characters (spawn, edit, clone, rename, set default, update clothing, delete).
- Saved outfits: save the clothes you wear, then wear, replace, rename or delete them.
- Noclip on F2, you stay where you stop.

**Weapon Options** (staff by default): 8 weapon categories, give or remove single weapons, get or remove
all, attachments, tints, set or refill ammo, unlimited ammo, no reload, spawn by name, parachute options.
**Weapon loadouts**: save your weapons with attachments, tints and ammo, then equip, rename, clone,
replace or delete them, and optionally get your default loadout back on every respawn.

**Vehicles**
- Spawner with every vehicle class, built from the models the game knows (addon cars should appear in
  their class), spawn by name, per-class permissions.
- Vehicle options: repair, wash, flip, delete, engine, doors (open, close, remove, bomb bay), windows,
  lights, every mod slot, turbo, xenon, tyre smoke, custom wheels, primary / secondary / pearlescent /
  wheel / dashboard / interior colours, custom RGB paint, liveries, extras, neon per side, window tint,
  plate text and style, anchor for boats, default radio station, and the vMenu extras.
- Saved vehicles keep every customization and the category you saved them under.

**Personal Vehicle**: mark the car you are driving, then control it from anywhere: engine, lights,
lock and unlock, horn, kick passengers, map blip. If it is destroyed, deleted or too far away, it is
cleared and the menu tells you why.

**World & Weather**: weather (dynamic or fixed), blackout, time presets, custom time, freeze time,
a server clock everyone shares, teleport to waypoint and to coordinates.

**Misc**: clear AI peds, cars and debris around you (props stay), normal area clear, show coordinates,
location display (street and area), hide HUD, and client preferences (menu side, spawn inside, 3D previews).

**What's special**
- Your look, not GTA's: every menu, list, slider, colour swatch, text box and HUD line is drawn by nva_lib.
- One permission per feature: `false` = open, `true` = ACE `nva.<feature>`, or a list of ACE nodes and
  Discord user / role IDs. `nva.all` passes everything. A master switch turns all checks off for testing.
- Server-checked: actions that affect others (teleports, bring, spectate, time, weather, clears,
  kicking passengers) are validated on the server, so a modded client can't fake them.
- Saved on the player's PC (KVP): preferences, saved peds, outfits, MP characters, vehicles, loadouts.
- vMenu ACE compatibility (`Config.Perms.vmenuAces = true`) for servers moving over from vMenu.

## Install

1. Put `nva_lib` and the inner `nva_menu_lite` folder (the one with `fxmanifest.lua`) in your server's `resources`.
2. `server.cfg`:
   ```
   ensure nva_lib
   ensure nva_menu_lite
   ```
3. Give yourself access, for example:
   ```
   add_ace group.admin nva.all allow
   add_principal identifier.license:<your license> group.admin
   ```
   Or set `Config.Perms.enabled = false` in `nva_menu_lite/config.lua` while testing.
4. In game: **F1** (or `/nvamenu`) opens the menu, **F2** toggles noclip. Players can rebind both in
   GTA Settings > Key Bindings > FiveM.

OneSync is needed (it is on by default on current FiveM servers): the server looks up players and
vehicles that may be far away.

## Permissions

Everything is in `nva_menu_lite/config.lua`:

- `Config.Perms.enabled`: master switch. `false` opens everything to everyone.
- `Config.Perms.allAce`: one ACE node that passes every check (default `nva.all`).
- `Config.Features.<feature>.perm`:
  - `false` - open to everyone
  - `true` - needs the ACE `nva.<feature>`
  - `{ ace = { 'group.vip' }, discord = { '123456789', 'role:987654321' } }` - any match passes
    (Discord roles through `Badger_Discord_API` by default; see `Config.Perms.discordRoleProvider`)
- Defaults: Player & Ped, Vehicles, Personal Vehicle, Misc Settings and client preferences are open to
  everyone. Online Players, Weapon Options, World & Weather, noclip, the two area clears and the vMenu
  player / vehicle extras are staff only.

## Saved data

Saves are stored on each player's PC with FiveM's KVP, which is tied to the resource name.
**Don't rename the `nva_menu_lite` resource**, or players lose their saves.

Already running the older `nva_menu`? Keep the folder named `nva_menu` if you want players to keep their saves.

## Framework support

nva_menu_lite works on standalone, vMenu-style, QBox, QBCore, and ESX servers. With `qb-weathersync` or
`Renewed-Weathersync` running, its weather and time menus control that script, so nothing fights over the
clock. Discord roles work through `Badger_Discord_API`.

## Credits and license

nva_menu_lite is based on [vMenu](https://github.com/TomGrobbe/vMenu) by Tom Grobbe (Vespura) and
[vMenu-lua](https://github.com/normal88/vMenu-lua) by normal88. Every file that comes from them says so at
the top, with what was changed. The full list is in [`nva_menu_lite/CREDITS.md`](nva_menu_lite/CREDITS.md).

Released under GPL-3.0 (see [`LICENSE`](LICENSE)). Not affiliated with vMenu or vMenu-lua.

`nva_lib` and `nva_inventory` are separate NVA Studio resources with their own licenses. nva_menu_lite only calls
them while they run, and none of their code is in this repository.

The NVA Studio name and logo are not covered by the GPL. If you share a changed version, give it your own name.

Support: https://discord.gg/RpmfNkMaTZ
