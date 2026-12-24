-- World & Weather (client): the section menu, plus Teleport to Waypoint / Coordinates.
-- Weather and Time come from vMenu-lua (WeatherOptions.lua, TimeOptions.lua in this
-- folder); the shared clock and weather are kept by src/world_weather/server.lua.

local hub = nil

-- Find the ground under x, y by moving up there step by step while the map loads.
-- Returns the ground z, or nil.
local function FindGround(entity, x, y)
    for z = 950.0, 0.0, -50.0 do
        SetEntityCoordsNoOffset(entity, x, y, z, false, false, false)
        RequestCollisionAtCoord(x, y, z)
        local deadline = GetGameTimer() + 500
        while not HasCollisionLoadedAroundEntity(entity) and GetGameTimer() < deadline do
            RequestCollisionAtCoord(x, y, z)
            Wait(0)
        end
        local found, groundZ = GetGroundZFor_3dCoord(x, y, z, false)
        if found then return groundZ end
    end
    return nil
end

--- Teleport yourself (and your vehicle if you're driving). Without z, the ground is found.
function NVA.TeleportTo(x, y, z)
    CreateThread(function()
        local ped = PlayerPedId()
        local vehicle = GetVehiclePedIsIn(ped, false)
        local entity = (vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped) and vehicle or ped

        DoScreenFadeOut(250)
        local fadeDeadline = GetGameTimer() + 1000
        while not IsScreenFadedOut() and GetGameTimer() < fadeDeadline do Wait(0) end

        FreezeEntityPosition(entity, true)
        if not z then
            z = FindGround(entity, x, y)
            if not z then
                z = 200.0
                NVA.Notify('~o~Could not find the ground there, you may fall.')
            end
        end

        RequestCollisionAtCoord(x, y, z)
        SetEntityCoords(entity, x, y, z, false, false, false, false)
        local deadline = GetGameTimer() + 5000
        while not HasCollisionLoadedAroundEntity(entity) and GetGameTimer() < deadline do
            RequestCollisionAtCoord(x, y, z)
            Wait(0)
        end
        FreezeEntityPosition(entity, false)
        DoScreenFadeIn(250)
    end)
end

local function TeleportToWaypoint()
    local blip = GetFirstBlipInfoId(8) -- 8 = waypoint
    if not DoesBlipExist(blip) then
        NVA.Notify('~r~Set a waypoint on the map first.')
        return
    end
    local wp = GetBlipInfoIdCoord(blip)
    NVA.TeleportTo(wp.x, wp.y, nil)
end

local function TeleportToCoords()
    local text = NVA_GetUserInput({ title = 'Teleport to coordinates (x y z)', maxLength = 64 })
    if not text or text == '' then return end

    local numbers = {}
    -- always decimal numbers: a whole one (-980) crashes the game
    for n in text:gmatch('-?%d+%.?%d*') do numbers[#numbers + 1] = tonumber(n) + 0.0 end
    local x, y, z = numbers[1], numbers[2], numbers[3]
    if not x or not y then
        NVA.Notify('~r~Type at least x and y, for example: 215.5 -810.2 30.7')
        return
    end
    NVA.TeleportTo(x, y, z)
end

local function BuildHub()
    if hub then return hub end
    hub = Menu:New('World & Weather', 'World & Weather')
    MenuController:AddMenu(hub)

    -- Weather and Time only when nva_menu keeps them (Config.World.sync)
    if NVA.WorldMenuEnabled() then
    NVA.AddLink(hub, 'Weather',
        'Change the weather for everyone, dynamic weather, snow, blackout.',
        NVA.AnyAccess({ 'weather', 'blackout' }), WeatherOptionsMenu.GetMenu)

    NVA.AddLink(hub, 'Time',
        'Change or freeze the time for everyone.',
        NVA.AnyAccess({ 'time_of_day', 'time_presets', 'freeze_time' }), TimeOptionsMenu.GetMenu)
    end

    local waypointBtn, coordsBtn
    if NVA.HasAccess('teleport_waypoint') then
        waypointBtn = MenuItem:New('Teleport to Waypoint', 'Teleport to the waypoint you set on the map. Takes your vehicle along if you are driving.')
        hub:AddMenuItem(waypointBtn)
    end
    if NVA.HasAccess('teleport_coords') then
        coordsBtn = MenuItem:New('Teleport to Coordinates', 'Type x y z (z is optional) and teleport there.')
        hub:AddMenuItem(coordsBtn)
    end

    hub.OnItemSelect = function(_, item)
        if item == waypointBtn and NVA.HasAccess('teleport_waypoint') then
            TeleportToWaypoint()
        elseif item == coordsBtn and NVA.HasAccess('teleport_coords') then
            TeleportToCoords()
        end
    end

    return hub
end

NVA.RegisterButton({
    id = 'world_weather',
    label = 'World & Weather',
    description = 'Weather, time of day and teleports.',
    order = 4,
    menu = BuildHub,
})
