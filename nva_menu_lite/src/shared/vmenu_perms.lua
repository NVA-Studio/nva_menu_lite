-- vMenu permission names -> nva_menu features (shared)
--
-- The vMenu feature files check permissions like
--   PermissionsManager.IsAllowed(PermissionsManager.Permission.POGod)
-- This file keeps that API but answers it with our own permission system:
-- every vMenu permission is mapped to a Config.Features key below, and
-- NVA.HasAccess decides (master switch, ACE, Discord IDs / roles).
--
-- With Config.Perms.vmenuAces = true, the old vMenu ACE names
-- (vMenu.Everything, vMenu.PlayerOptions.All, vMenu.PlayerOptions.God, ...)
-- also grant the matching feature, so an existing vMenu permission setup
-- keeps working.

NVA = NVA or {}

NVA.VMENU_MAP = {
    -- Online Players (ours)
    OPMenu = 'online_players',
    OPSpectate = 'spectate',
    OPTeleport = 'teleport_to_player',
    OPSummon = 'bring_player',
    OPWaypoint = 'player_gps',

    -- Player & Ped
    POMenu = 'player_options',
    POGod = 'godmode',
    POInvisible = 'invisible',
    POUnlimitedStamina = 'unlimited_stamina',
    POSuperjump = 'super_jump',
    POFastRun = 'fast_run',
    POFastSwim = 'fast_swim',
    PONoRagdoll = 'no_ragdoll',
    POMaxHealth = 'heal_armor',
    POMaxArmor = 'heal_armor',
    POCleanPlayer = 'clean_dry',
    PODryPlayer = 'clean_dry',
    POWetPlayer = 'clean_dry',
    POClearBlood = 'clean_dry',
    PONeverWanted = 'player_extras',
    POSetWanted = 'player_extras',
    POIgnored = 'player_extras',
    POStayInVehicle = 'player_extras',
    POFreeze = 'player_extras',
    POScenarios = 'player_extras',
    POSuicide = 'player_extras',
    PAMenu = 'player_options',
    PASpawnNew = 'ped_selector',
    PAAddonPeds = 'ped_selector',
    PACustomize = 'ped_clothing',
    PASpawnSaved = 'saved_peds',
    MPMenu = 'mp_character',
    NoClip = 'noclip',

    -- Vehicles
    VOMenu = 'vehicle_options',
    VORepair = 'vehicle_repair',
    VOWash = 'vehicle_wash',
    VOKeepClean = 'vehicle_wash',
    VOFlip = 'vehicle_flip',
    VODelete = 'vehicle_delete',
    VOMod = 'vehicle_mods',
    VOColors = 'vehicle_mods',
    VOLiveries = 'vehicle_mods',
    VOComponents = 'vehicle_mods',
    VOUnderglow = 'vehicle_mods',
    VOChangePlate = 'vehicle_mods',
    VOEngine = 'vehicle_controls',
    VODoors = 'vehicle_controls',
    VOWindows = 'vehicle_controls',
    VOLights = 'vehicle_controls',
    VOAlarm = 'vehicle_controls',
    VONoSiren = 'vehicle_controls',
    VOFixOrDestroyTires = 'vehicle_controls',
    VOCycleSeats = 'vehicle_controls',
    VOGod = 'vehicle_extras',
    VOInvisible = 'vehicle_extras',
    VOFreeze = 'vehicle_extras',
    VOTorqueMultiplier = 'vehicle_extras',
    VOPowerMultiplier = 'vehicle_extras',
    VOSpeedLimiter = 'vehicle_extras',
    VOBikeSeatbelt = 'vehicle_extras',
    VONoHelmet = 'vehicle_extras',
    VOEngineAlwaysOn = 'vehicle_extras',
    VOFlashHighbeamsOnHonk = 'vehicle_extras',
    VODisableTurbulence = 'vehicle_extras',
    VODestroyEngine = 'vehicle_extras',
    VOAnchorBoat = 'vehicle_extras',
    VOInfiniteFuel = 'vehicle_extras',
    VOFlares = 'vehicle_extras',
    VOPlaneBombs = 'vehicle_extras',
    VOBypassExtraDamage = 'vehicle_extras',
    VSMenu = 'vehicle_spawner',
    VSSpawnByName = 'vehicle_spawner',
    VSAddon = 'vehicle_spawner',
    SVMenu = 'saved_vehicles',
    SVSpawn = 'saved_vehicles',

    -- Vehicle spawner classes (only restricted if you list them in Config.Features)
    VSCompacts = 'vehicle_class_compacts',
    VSSedans = 'vehicle_class_sedans',
    VSSUVs = 'vehicle_class_suvs',
    VSCoupes = 'vehicle_class_coupes',
    VSMuscle = 'vehicle_class_muscle',
    VSSportsClassic = 'vehicle_class_sports_classics',
    VSSports = 'vehicle_class_sports',
    VSSuper = 'vehicle_class_super',
    VSMotorcycles = 'vehicle_class_motorcycles',
    VSOffRoad = 'vehicle_class_off_road',
    VSIndustrial = 'vehicle_class_industrial',
    VSUtility = 'vehicle_class_utility',
    VSVans = 'vehicle_class_vans',
    VSCycles = 'vehicle_class_cycles',
    VSBoats = 'vehicle_class_boats',
    VSHelicopters = 'vehicle_class_helicopters',
    VSPlanes = 'vehicle_class_planes',
    VSService = 'vehicle_class_service',
    VSEmergency = 'vehicle_class_emergency',
    VSMilitary = 'vehicle_class_military',
    VSCommercial = 'vehicle_class_commercial',
    VSTrains = 'vehicle_class_trains',
    VSOpenWheel = 'vehicle_class_open_wheel',

    -- World & Weather
    TOMenu = 'world_weather',
    TOSetTime = 'time_of_day',
    TOPresets = 'time_presets',
    TOFreezeTime = 'freeze_time',
    WOMenu = 'world_weather',
    WOSetWeather = 'weather',
    WODynamic = 'weather',
    WORandomizeClouds = 'weather',
    WORemoveClouds = 'weather',
    WOBlackout = 'blackout',
    WOVehBlackout = 'blackout',
    MSTeleportToWp = 'teleport_waypoint',
    MSTeleportToCoord = 'teleport_coords',

    -- Misc
    MSMenu = 'misc_options',
    MSClearArea = 'clear_area',
    VOAnchorBoat = 'vehicle_anchor',
    MSShowCoordinates = 'show_coordinates',
    MSShowLocation = 'location_display',

    -- Weapon Options (vMenu's per-weapon permissions are replaced by the weapon_cat_* entries)
    WPMenu = 'weapon_options',
    WPGetAll = 'weapon_get_all',
    WPRemoveAll = 'weapon_remove_all',
    WPUnlimitedAmmo = 'weapon_unlimited_ammo',
    WPNoReload = 'weapon_no_reload',
    WPSetAllAmmo = 'weapon_ammo',
    WPSpawnByName = 'weapon_spawn_by_name',
    WPParachute = 'weapon_parachute',
    WLMenu = 'weapon_loadouts',
    WLEquip = 'weapon_loadout_equip',
    WLEquipOnRespawn = 'weapon_loadout_on_respawn',

    -- Personal Vehicle (vMenu's stance, doors, alarm and exclusive driver are not included)
    PVMenu = 'personal_vehicle',
    PVToggleEngine = 'pv_engine',
    PVToggleLights = 'pv_lights',
    PVLockDoors = 'pv_lock_doors',
    PVSoundHorn = 'pv_horn',
    PVKickPassengers = 'pv_kick_passengers',
    PVAddBlip = 'pv_blip',
}

-- vMenu's ACE names: vMenu.<Category>.<Name>, plus vMenu.<Category>.All
local ACE_CATEGORIES = {
    OP = 'OnlinePlayers', PO = 'PlayerOptions', VO = 'VehicleOptions', VS = 'VehicleSpawner',
    SV = 'SavedVehicles', PA = 'PlayerAppearance', MP = 'MpPedCustomization', TO = 'TimeOptions',
    WO = 'WeatherOptions', MS = 'MiscSettings', WP = 'WeaponOptions', WL = 'WeaponLoadouts',
    PV = 'PersonalVehicle',
}

-- feature -> list of vMenu ACE names that also grant it (used when Config.Perms.vmenuAces = true)
NVA.VMENU_ACES = {}
do
    local seen = {}
    local function add(feature, ace)
        seen[feature] = seen[feature] or {}
        if seen[feature][ace] then return end
        seen[feature][ace] = true
        NVA.VMENU_ACES[feature] = NVA.VMENU_ACES[feature] or {}
        table.insert(NVA.VMENU_ACES[feature], ace)
    end

    for perm, feature in pairs(NVA.VMENU_MAP) do
        local category = ACE_CATEGORIES[perm:sub(1, 2)]
        if category then
            local name = perm:sub(3)
            add(feature, ('vMenu.%s.%s'):format(category, name))
            if name ~= 'Menu' then add(feature, ('vMenu.%s.All'):format(category)) end
            if perm:sub(1, 2) == 'MP' then add(feature, 'vMenu.MPPedCustomization.' .. name) end
        else
            add(feature, 'vMenu.' .. perm) -- e.g. vMenu.NoClip
        end
    end
    -- vMenu gives Teleport Into Player Vehicle with its Teleport permission
    add('teleport_into_vehicle', 'vMenu.OnlinePlayers.Teleport')
    add('teleport_into_vehicle', 'vMenu.OnlinePlayers.All')
end

-- ---------------------------------------------------------------------------
-- PermissionsManager (same API the vMenu files use)
-- ---------------------------------------------------------------------------
PermissionsManager = PermissionsManager or {}
PermissionsManager.Permission = setmetatable({}, { __index = function(_, name) return name end })
PermissionsManager.ArePermissionsSetup = PermissionsManager.ArePermissionsSetup or false

local warned = {}
local function FeatureFor(permission)
    local feature = NVA.VMENU_MAP[permission]
    if not feature and not warned[permission] then
        warned[permission] = true
        print(('[nva_menu_lite] vMenu permission "%s" is not mapped to a feature; it is denied.'):format(tostring(permission)))
    end
    return feature
end

PermissionsManager.FeatureFor = FeatureFor

if IsDuplicityVersion() then
    function PermissionsManager.IsAllowed(permission, source)
        local feature = FeatureFor(permission)
        if not feature or source == nil then return false end
        return NVA.HasAccess(tonumber(source) or source, feature)
    end
else
    function PermissionsManager.IsAllowed(permission)
        local feature = FeatureFor(permission)
        if not feature then return false end
        return NVA.HasAccess(feature)
    end
end
