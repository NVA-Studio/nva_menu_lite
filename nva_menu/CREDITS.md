# Credits

nva_menu_lite uses code from two other projects. Their authors keep the credit for that code.

## vMenu, by Tom Grobbe (Vespura)

- Original project: https://github.com/TomGrobbe/vMenu
- Copyright (C) 2017-2026 Tom Grobbe, https://www.tomgrobbe.com/
- vMenu contributors (as listed by vMenu-lua): Deltanic, Brigliar, IllusiveTea, Shayan Doust, zr0iq, Golden and others.

## vMenu-lua, by normal88 ("Normal", VSX Studio)

- Project: https://github.com/normal88/vMenu-lua
- A full Lua rewrite of vMenu. nva_menu_lite's feature menus started from vMenu-lua commit `0700b55` (26 Oct 2026).

## Files that come from vMenu-lua

Each of these files starts with a short header naming the original file and what was changed for nva_menu_lite.

- `src/player_options/PlayerOptions.lua`, `PlayerAppearance.lua`, `MpPedCustomization.lua`
- `src/vehicle_options/VehicleSpawner.lua`, `SavedVehicles.lua`, `VehicleOptions.lua`
- `src/weapon_options/WeaponOptions.lua`, `WeaponLoadouts.lua`, and `categories.lua` (the weapon lists, moved out of `WeaponOptions.lua`)
- `src/world_weather/TimeOptions.lua`, `WeatherOptions.lua`
- `src/world_weather/server.lua` (based on the time and weather part of vMenu-lua's `server/main.lua`)
- `src/common/modules/*.lua` (except `Locale.lua`), `src/common/data/*.lua`, `src/common/enums/Icon.lua`
- `src/misc_settings/client.lua` and `src/personal_vehicle/client.lua` take their logic from vMenu-lua's
  `MiscSettings.lua` and `PersonalVehicle.lua`.
- `src/core/ui/menu.lua` re-implements the API of vMenu-lua's `Menu.lua`, `MenuController.lua` and `items/`.
  The drawing is new: menus are drawn by nva_lib instead of GTA natives.

## Parts that come from C# vMenu

vMenu-lua does not have these. They follow the classic C# vMenu (the last version before vMenu's
October 2026 restructure, which is under GPL-3.0):

- `src/vehicle_options/VehicleOptionsMore.lua`: Anchor Boat, Default Radio Station
- `src/vehicle_options/VehicleOptions.lua`: Remove Door, Delete Removed Doors, Bomb Bay
- `src/player_options/MpPedCustomization.lua`: Update Character Clothing
- `src/online_players/`: Teleport into vehicle, GPS route
- `src/personal_vehicle/`: network control before remote actions, kicking passengers through the server
- `src/weapon_options/WeaponOptions.lua`: how Unlimited Ammo works

## Written for this project

nva_lib, `config.lua`, `src/core/root.lua`, `src/core/access.lua`, `src/core/ui/input.lua`,
`src/shared/*`, `src/weapon_options/server.lua`, `src/online_players/*`, `src/misc_options/*`, `src/personal_vehicle/server.lua`,
Saved Outfits in `src/player_options/client.lua`, and the `client.lua` section files (apart from the
logic credited above).

## Licenses

- `licenses/vMenu-legacy-license.md`: the license vMenu used until 2 August 2026
  (use and edit with credit, don't claim it as your own, link the original, no selling).
  vMenu-lua's README says vMenu-lua follows this license and may not be sold.
  vMenu-lua has no license file of its own.
- `licenses/vMenu-LICENSE-GPL-3.0.md`: vMenu's license since 2 August 2026 (GPL-3.0-or-later).
  The C# vMenu parts listed above come from a GPL-3.0 version.

nva_menu_lite is free and is not to be sold. It is not affiliated with vMenu or vMenu-lua.
