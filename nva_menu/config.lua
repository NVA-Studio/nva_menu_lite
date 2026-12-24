Config = {}

-- ---------------------------------------------------------------------------
-- Menu
-- ---------------------------------------------------------------------------
Config.Menu = {
    key           = 'F1',              -- default key (players can rebind in GTA key settings)
    keyLabel      = 'Open nva menu',   -- label shown in the key binding settings
    command       = 'nvamenu',         -- /nvamenu also toggles the menu
    title         = 'NVA Menu Lite',
    position      = 'right',           -- 'right' or 'left' (players can change it in Client Preferences)
    lockedButtons = 'hide',            -- no-permission buttons and options: 'hide' = vMenu style, 'disable' = show greyed out
    keyHints      = true,              -- GTA key hints (Select / Back / Rotate) bottom-right while the menu is open
}

Config.Noclip = {
    key      = 'F2',                   -- default noclip key (players can rebind it)
    keyLabel = 'Toggle noclip (nva menu)',
}

-- ---------------------------------------------------------------------------
-- Permissions
-- ---------------------------------------------------------------------------
Config.Perms = {
    -- MASTER SWITCH
    --   false = everything is open to everyone (testing / fun)
    --   true  = each feature below uses its own `perm` setting
    enabled = true,

    -- Optional: anyone with this ACE node passes EVERY check (handy for owners).
    -- server.cfg:  add_ace group.admin nva.all allow
    allAce = 'nva.all',

    -- true = the old vMenu ACE names also work (vMenu.Everything,
    -- vMenu.PlayerOptions.All, vMenu.VehicleOptions.Repair, ...), so an existing
    -- vMenu permissions.cfg keeps working. The full mapping is in
    -- src/shared/vmenu_perms.lua.
    vmenuAces = false,

    -- Used for 'role:<id>' entries in a feature's `discord` list.
    -- Return a list of the player's Discord role IDs. The default works with
    -- Badger_Discord_API if it is running; swap in whatever you use.
    discordRoleProvider = function(src)
        if GetResourceState('Badger_Discord_API') ~= 'started' then return {} end
        return exports.Badger_Discord_API:GetDiscordRoles(src) or {}
    end,
}

-- ---------------------------------------------------------------------------
-- Features
--
-- perm = false   -> open to everyone, even when Config.Perms.enabled = true
-- perm = true    -> restricted, ACE node "nva.<feature_name>"
-- perm = { ... } -> restricted, access if ANY entry matches:
--     ace     = { 'nva.noclip', 'group.admin' }      -- any ACE node
--     discord = { '123456789012345678',               -- Discord user ID
--                 'role:987654321098765432' }         -- Discord role ID
-- A feature that is not listed here is open.
-- Permission changes apply to an open session after a reconnect.
--
-- server.cfg examples:
--     add_ace group.admin nva.all allow
--     add_ace group.moderator nva.noclip allow
--     add_ace identifier.discord:123456789012345678 nva.noclip allow
-- ---------------------------------------------------------------------------
Config.Features = {
    -- Root menu buttons (these ids must match the button folders)
    online_players = { perm = true },
    player_options = { perm = false },
    weapon_options = { perm = true },     -- staff only by default; set false to give everyone weapons
    vehicle_options = { perm = false },
    personal_vehicle = { perm = false },
    world_weather  = { perm = true },
    misc_options   = { perm = false },
    misc_settings  = { perm = false },

    -- Online Players
    spectate           = { perm = true },
    teleport_to_player = { perm = true },
    bring_player       = { perm = true },
    teleport_into_vehicle = { perm = true },
    player_gps         = { perm = true },  -- waypoint to a player

    -- Player & Ped
    godmode           = { perm = false },
    invisible         = { perm = false },
    unlimited_stamina = { perm = false },
    super_jump        = { perm = false },
    fast_run          = { perm = false },
    fast_swim         = { perm = false },
    heal_armor        = { perm = false },
    clean_dry         = { perm = false },  -- clean, dry, wet, clear blood
    no_ragdoll        = { perm = false },
    player_extras     = { perm = true },   -- vMenu extras: never wanted, wanted level, everyone ignores you,
                                           -- stay in vehicle, freeze yourself, scenarios, suicide
    ped_selector      = { perm = false },  -- change your ped model
    ped_clothing      = { perm = false },  -- clothes and props of your current ped
    mp_character      = { perm = false },  -- MP character creator (face, hair, tattoos, clothes)
    saved_peds        = { perm = false },  -- saved peds and saved MP characters
    saved_outfits     = { perm = false },  -- saved outfits: clothes and props of your current ped
    noclip            = { perm = true },

    -- Weapon Options (everything below needs weapon_options first)
    weapon_cat_handguns     = { perm = false },
    weapon_cat_rifles       = { perm = false },  -- assault rifles
    weapon_cat_shotguns     = { perm = false },
    weapon_cat_machine_guns = { perm = false },  -- SMGs and LMGs
    weapon_cat_snipers      = { perm = false },
    weapon_cat_heavy        = { perm = false },  -- RPG, minigun, grenade launchers, ...
    weapon_cat_throwables   = { perm = false },
    weapon_cat_melee        = { perm = false },
    weapon_get_all          = { perm = false },  -- every weapon from the categories you have
    weapon_remove_all       = { perm = false },
    weapon_ammo             = { perm = false },  -- set all ammo, refill all, refill one weapon
    weapon_unlimited_ammo   = { perm = false },
    weapon_no_reload        = { perm = false },
    weapon_components       = { perm = false },  -- attachments
    weapon_tints            = { perm = false },
    weapon_spawn_by_name    = { perm = false },  -- also needs the weapon's category (weapons in no category: this alone)
    weapon_parachute        = { perm = false },
    weapon_loadouts           = { perm = false },  -- Weapon Loadouts: save, rename, clone, replace, delete
    weapon_loadout_equip      = { perm = false },  -- equip a saved loadout (locked categories are skipped)
    weapon_loadout_on_respawn = { perm = false },  -- equip your default loadout when you (re)spawn

    -- Vehicle
    vehicle_spawner  = { perm = false },
    saved_vehicles   = { perm = false },
    vehicle_repair   = { perm = false },
    vehicle_wash     = { perm = false },
    vehicle_flip     = { perm = false },
    vehicle_delete   = { perm = false },
    vehicle_mods     = { perm = false },   -- mods, tuning, colours, neon, liveries, extras, plate
    vehicle_controls = { perm = false },   -- engine, doors, windows, lights, alarm, siren, tyres, seats
    vehicle_anchor        = { perm = false },  -- Anchor Boat
    vehicle_default_radio = { perm = false },  -- Default Radio Station (saved on the player's PC)
    vehicle_extras   = { perm = true },    -- vMenu extras: vehicle god mode, invisible, power / torque
                                           -- multipliers, speed limiter, plane bombs, flares, ...
    -- Optional: lock spawner classes. Each one listed here is restricted like any other feature.
    -- Names: vehicle_class_<class>, e.g. super, emergency, military, sports, helicopters, planes.
    -- vehicle_class_emergency = { perm = true },
    -- vehicle_class_military  = { perm = true },

    -- Personal Vehicle (everything below needs personal_vehicle first)
    pv_engine          = { perm = false },
    pv_lights          = { perm = false },
    pv_lock_doors      = { perm = false },
    pv_horn            = { perm = false },
    pv_kick_passengers = { perm = false },  -- done by the server, only from your own personal vehicle
    pv_blip            = { perm = false },

    -- World & Weather
    weather           = { perm = true },
    time_of_day       = { perm = true },   -- any hour / minute
    time_presets      = { perm = true },   -- the preset buttons (morning, noon, ...)
    freeze_time       = { perm = true },
    blackout          = { perm = true },
    teleport_waypoint = { perm = true },
    teleport_coords   = { perm = true },

    -- Misc
    clear_ai           = { perm = true },
    clear_area         = { perm = true },
    client_preferences = { perm = false },

    -- Misc Settings (each one is saved per player)
    show_coordinates   = { perm = false },
    location_display   = { perm = false },  -- street and area name
    hide_hud           = { perm = false },
}

-- ---------------------------------------------------------------------------
-- nva_inventory: weapons you spawn from the menu go into the inventory as items
-- (only when nva_inventory is running). Off = weapons go straight into your hands like before.
Config.Inventory = {
    UseNvaInventory = false,
    WeaponAmmo = 250,   -- rounds a spawned weapon comes with
}

-- World & Weather (the time and weather everyone sees)
-- ---------------------------------------------------------------------------
Config.World = {
    -- 'auto': with qb-weathersync or Renewed-Weathersync (Qbox), the Weather and Time menus control it. With
    -- another weather script (cd_easytime, vSync...) nva_menu_lite leaves the time and weather to it and hides
    -- those menus: two scripts setting the clock make the sky flicker between day and night.
    -- true = always nva_menu_lite's own clock and weather, false = never.
    sync                  = 'auto',
    startHour             = 9,        -- time when the server starts
    minuteDuration        = 2000,     -- real milliseconds per in-game minute (GTA default 2000)
    freezeTime            = false,    -- start with the clock frozen
    startWeather          = 'CLEAR',
    dynamicWeather        = true,     -- change the weather by itself (players with "weather" can toggle it)
    dynamicWeatherMinutes = 10,       -- real minutes between dynamic weather changes
}

-- ---------------------------------------------------------------------------
-- Misc Options
-- ---------------------------------------------------------------------------
Config.Clear = {
    radius = 100.0,    -- metres around the player for "Clear AI & Debris" and "Clear Area"
}
