# nva_menu_lite

A FiveM player and staff menu written in Lua and rendered with **nva_lib**. Includes vehicle spawning and tuning, weapons and loadouts, peds, MP character customization, saved presets, time/weather controls, and ACE/Discord permissions.

> **Requires `nva_lib`:** Claim `NVA Lib - UI Library` for free from the NVA Studio Tebex store and ensure `nva_lib` starts **before** `nva_menu_lite`.

---

## Requirements

- `nva_lib` (started before `nva_menu_lite`)
- **OneSync** enabled (on by default on current FiveM builds)

---

## Installation

1. Place both `nva_lib` and `nva_menu_lite` into your server's `resources/` folder (ensure each folder contains `fxmanifest.lua` directly inside it).
2. Add both resources to your `server.cfg` in this exact order:

```cfg
ensure nva_lib
ensure nva_menu_lite
```

3. Grant admin permissions in `server.cfg`:

```cfg
add_ace group.admin nva.all allow
add_principal identifier.license:<your_license> group.admin
```

*(To open all features to everyone while testing, set `Config.Perms.enabled = false` in `nva_menu_lite/config.lua`.)*

---

## Languages

The menu is available in English, Spanish, Portuguese, French, German, Italian, Dutch, Polish and Turkish.

Add one line to `server.cfg` (needs the latest `nva_lib`):

```
setr nva_locale es
```

Codes: `en`, `es`, `pt`, `fr`, `de`, `it`, `nl`, `pl`, `tr`. Or set `Config.Locale` in `nva_lib`. To change a translation, edit `locales/<code>.json`.

Weapon, attachment and tint names, walking styles, ped and cloud names, keybind names and map blip names stay in English.

## Default Keybinds & Commands

| Key / Command | Action |
|---------------|--------|
| `F1` or `/nvamenu` | Open menu |
| `F2` | Toggle noclip (staff by default) |

Players can change both keybinds under **Settings > Key Bindings > FiveM**.

---

## Permissions (`config.lua`)

All permissions are configured in `nva_menu_lite/config.lua`:

- **`Config.Perms.enabled`:** Master switch (`false` = all features open to everyone).
- **`Config.Perms.allAce`:** Master ACE node that grants full access (default: `nva.all`).
- **`Config.Perms.vmenuAces`:** Set to `true` to recognize existing vMenu permission nodes from an existing `permissions.cfg`.
- **`Config.Features.<feature>.perm`:**
  - `false` — Open to all players
  - `true` — Requires `nva.<feature>` ACE permission
  - `{ ace = { 'group.vip' }, discord = { '123456789', 'role:987654321' } }` — Passes if the player matches any listed ACE node or Discord user/role ID (uses `Badger_Discord_API` by default; configurable via `Config.Perms.discordRoleProvider`).

**Default access:** Player & Ped, Vehicles, Personal Vehicle, Misc Settings, and client preferences are open to everyone. Online Players, Weapon Options, World & Weather, noclip, area clears, and staff player/vehicle extras require permissions.

---

## Time & Weather

`Config.World.sync = 'auto'` (default):
* **qb-weathersync** running: the Weather and Time menus control qb-weathersync (weather, dynamic weather, blackout, time, freeze), so QB scripts that use it keep working. Snow effects and vehicle-light blackout are hidden (qb-weathersync has neither).
* **Renewed-Weathersync** running (Qbox's default): the same, except dynamic weather. Renewed runs its own forecast; manage it with its `/weather` command. Setting a weather from nva_menu_lite holds it until you set another.
* **Another weather script** (cd_easytime, vSync...): nva_menu_lite leaves the time and weather to it and hides its Weather and Time menus. Two scripts setting the clock make the sky flicker between day and night.
* **None**: nva_menu_lite keeps the time and weather itself.

Set `true` to always use nva_menu_lite's own clock and weather, or `false` to never.

## Important: Do Not Rename `nva_menu_lite`

Player preferences, saved vehicles, saved outfits, MP characters, saved peds, and weapon loadouts are saved locally via FiveM KVP, which is tied to the resource folder name. **Keep the folder named `nva_menu_lite`** so players do not lose their saved data.

Already running the older `nva_menu`? Keep the folder named `nva_menu` if you want players to keep their saves.

## nva_inventory

Set `Config.Inventory.UseNvaInventory = true` to give weapons from Weapon Options as inventory items
(equip, spawn by name and Get All). It only does this while nva_inventory is running; otherwise weapons
go straight into your hands. The server checks the same weapon permissions before giving anything.
Weapon Loadouts and the parachute still give weapons directly.
