-- Misc Options (client): Clear AI & Debris, Clear Area, Client Preferences.
-- The clears go through the server (src/misc_options/server.lua), which checks
-- the permission and tells every player's game to clear the same spot: each
-- game can only delete the entities it controls.

local hub = nil
local prefsMenu = nil

-- Players' peds and vehicles with a player inside are never touched.
local function HasPlayerInside(vehicle)
    for seat = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        local ped = GetPedInVehicleSeat(vehicle, seat)
        if ped ~= 0 and IsPedAPlayer(ped) then return true end
    end
    return false
end

local function DeleteIfMine(entity)
    if not NetworkGetEntityIsNetworked(entity) or NetworkHasControlOfEntity(entity) then
        SetEntityAsMissionEntity(entity, true, true)
        DeleteEntity(entity)
    end
end

-- "AI" = the game's own population: entities no script marked as its own
-- (mission entities). That keeps peds / cars other resources rely on.
local function ClearAiAndDebris(pos, radius)
    for _, ped in ipairs(GetGamePool('CPed')) do
        if not IsPedAPlayer(ped) and not IsEntityAMissionEntity(ped)
            and #(GetEntityCoords(ped) - pos) <= radius then
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle == 0 or not HasPlayerInside(vehicle) then
                DeleteIfMine(ped)
            end
        end
    end
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if not IsEntityAMissionEntity(vehicle) and not HasPlayerInside(vehicle)
            and #(GetEntityCoords(vehicle) - pos) <= radius then
            DeleteIfMine(vehicle)
        end
    end
    RemoveDecalsInRange(pos.x, pos.y, pos.z, radius)          -- blood, bullet holes
    ClearAreaOfProjectiles(pos.x, pos.y, pos.z, radius, 0)     -- grenades, rockets in flight
    RemoveParticleFxInRange(pos.x, pos.y, pos.z, radius)       -- leftover effects
end

local function ClearAreaNormal(pos, radius)
    ClearAreaOfEverything(pos.x, pos.y, pos.z, radius, false, false, false, false)
    RemoveDecalsInRange(pos.x, pos.y, pos.z, radius)
end

-- Only the server sends this (after its permission check).
RegisterNetEvent('nva_menu:misc:doClear', function(kind, pos, radius)
    if type(pos) ~= 'vector3' and type(pos) ~= 'table' then return end
    local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
    radius = tonumber(radius)
    if not (x and y and z and radius) then return end
    pos = vector3(x, y, z)
    if #(GetEntityCoords(PlayerPedId()) - pos) > 1000.0 then return end -- nothing of ours is there

    if kind == 'ai' then
        ClearAiAndDebris(pos, radius)
    elseif kind == 'area' then
        ClearAreaNormal(pos, radius)
    end
end)

-- ---------------------------------------------------------------------------
-- Client Preferences (saved on this PC, see NVA.Prefs in src/core/root.lua)
-- ---------------------------------------------------------------------------
local PREF_ITEMS = {
    { key = 'menuLeft', label = 'Menu on the Left', description = 'Show this menu on the left side of the screen.' },
    { key = 'spawnInside', label = 'Spawn Inside Vehicle', description = 'Put yourself in the driver seat when you spawn a vehicle (spawner and saved vehicles).' },
    { key = 'replacePrevious', label = 'Replace Previous Vehicle', description = 'Delete the vehicle you spawned before when you spawn a new one.' },
    { key = 'pedPreview', label = '3D Character Preview', description = 'Show saved peds and MP characters in 3D next to the menu while you browse them. Q / E rotate.' },
    { key = 'vehiclePreview', label = '3D Vehicle Preview', description = 'Show vehicles in 3D next to the menu in the spawner and saved vehicles. Q / E rotate.' },
}

local function BuildPrefs()
    if prefsMenu then return prefsMenu end
    prefsMenu = Menu:New('Client Preferences', 'Saved on your PC')
    MenuController:AddMenu(prefsMenu)

    local items = {}
    for _, p in ipairs(PREF_ITEMS) do
        local item = MenuCheckboxItem:New(p.label, p.description, NVA.Prefs.Get(p.key) == true)
        item.ItemData = p.key
        items[#items + 1] = item
        prefsMenu:AddMenuItem(item)
    end

    prefsMenu.OnMenuOpen = function()
        for _, item in ipairs(items) do item.Checked = NVA.Prefs.Get(item.ItemData) == true end
    end
    prefsMenu.OnCheckboxChange = function(_, item, _, checked)
        if item.ItemData then NVA.Prefs.Set(item.ItemData, checked) end
    end
    return prefsMenu
end

local function BuildHub()
    if hub then return hub end
    hub = Menu:New('Misc Options', 'Misc Options')
    MenuController:AddMenu(hub)

    local radius = math.floor(tonumber(Config.Clear and Config.Clear.radius) or 100)
    local clearAiBtn, clearAreaBtn

    if NVA.HasAccess('clear_ai') then
        clearAiBtn = MenuItem:New('Clear AI & Debris',
            ('Removes AI peds, AI vehicles, blood and bullet marks within %d m, for everyone. Props, players and script-owned peds / vehicles stay.'):format(radius))
        hub:AddMenuItem(clearAiBtn)
    end
    if NVA.HasAccess('clear_area') then
        clearAreaBtn = MenuItem:New('Clear Area',
            ('Normal GTA area clear within %d m, for everyone: peds, vehicles, damage and dirt.'):format(radius))
        hub:AddMenuItem(clearAreaBtn)
    end

    NVA.AddLink(hub, 'Client Preferences',
        'Your own settings, saved on your PC: menu side, spawn inside vehicle, 3D previews.',
        NVA.HasAccess('client_preferences'), BuildPrefs)

    hub.OnItemSelect = function(_, item)
        if item == clearAiBtn then
            TriggerServerEvent('nva_menu:misc:clear', 'ai')
        elseif item == clearAreaBtn then
            TriggerServerEvent('nva_menu:misc:clear', 'area')
        end
    end
    return hub
end

NVA.RegisterButton({
    id = 'misc_options',
    label = 'Misc Options',
    description = 'Clear AI, clear area and your preferences.',
    order = 5,
    menu = BuildHub,
})
