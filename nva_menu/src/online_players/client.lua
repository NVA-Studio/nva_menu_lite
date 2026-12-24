-- Online Players (client): player list, spectate, teleport to player, bring player.
-- Every action is checked again on the server (src/online_players/server.lua);
-- the checks here only decide what the menu shows.

local SPECTATE_DEPTH = 15.0  -- while spectating, your hidden character waits this far below the target
local FOLLOW_MS = 500        -- how often your hidden character catches up with the target
local LOST_MS = 8000         -- stop spectating if the target can't be found for this long
local REPLY_MS = 6000        -- stop waiting for a spectate reply from the server after this long

local FEATURE = {            -- menu item id -> Config.Features key
    spectate = 'spectate',
    teleport_to = 'teleport_to_player',
    bring = 'bring_player',
    teleport_vehicle = 'teleport_into_vehicle',
    gps = 'player_gps',
}

local players = nil          -- from the server: nil = loading, false = failed, table = loaded

local pendingSpectate = nil  -- server id we asked the server about, waiting for its reply
local spec = nil             -- spectate state while spectating, nil otherwise
local followToken = 0        -- changes whenever spectating starts or stops, ends old follow loops
local busy = false           -- a teleport or spectate step is running

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
local function myServerId()
    return GetPlayerServerId(PlayerId())
end

local function findPlayer(id)
    if type(players) ~= 'table' then return nil end
    for _, p in ipairs(players) do
        if p.id == id then return p end
    end
    return nil
end

-- The ped of a player by server id, or nil if they are not loaded near you.
local function pedOf(serverId)
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then return nil end -- careful: GetPlayerPed(-1) would be YOUR ped
    local ped = GetPlayerPed(player)
    if ped == 0 or not DoesEntityExist(ped) then return nil end
    return ped
end

-- Accepts a vector3 (or {x, y, z}) from the server, returns a vector3 or nil.
local function toCoords(c)
    if type(c) ~= 'vector3' and type(c) ~= 'table' then return nil end
    local x, y, z = tonumber(c.x), tonumber(c.y), tonumber(c.z)
    if not (x and y and z) then return nil end
    return vector3(x, y, z)
end

local function fadeOut()
    DoScreenFadeOut(250)
    local deadline = GetGameTimer() + 1000
    while not IsScreenFadedOut() and GetGameTimer() < deadline do Wait(0) end
end

-- Move your character and wait for the ground to load so you don't fall
-- through the map. The character stays frozen while it loads.
local function warp(coords, heading)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
    if heading then SetEntityHeading(ped, heading) end

    local deadline = GetGameTimer() + 5000
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < deadline do
        RequestCollisionAtCoord(coords.x, coords.y, coords.z)
        Wait(0)
    end
    FreezeEntityPosition(ped, false)
end

-- Your own character while spectating: frozen, invisible, no collision, can't be hurt.
local function setHidden(hidden)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, hidden)
    SetEntityVisible(ped, not hidden, false)
    SetEntityCollision(ped, not hidden, not hidden)
    SetEntityInvincible(ped, hidden)
end

local function placeUnder(coords)
    SetEntityCoords(PlayerPedId(), coords.x, coords.y, coords.z - SPECTATE_DEPTH, false, false, false, false)
end

-- Run fn in its own thread, unless another teleport/spectate step is running.
local function exclusive(fn)
    if busy then return false end
    busy = true
    CreateThread(function()
        local ok, err = pcall(fn)
        busy = false
        if not ok then
            DoScreenFadeIn(0) -- never leave the screen black
            print(('[nva_menu_lite] online_players error: %s'):format(tostring(err)))
        end
    end)
    return true
end

-- Like exclusive, but waits (up to 10 s) for a running step to finish first.
local function whenFree(fn)
    CreateThread(function()
        local deadline = GetGameTimer() + 10000
        while busy and GetGameTimer() < deadline do Wait(100) end
        exclusive(fn)
    end)
end

-- ---------------------------------------------------------------------------
-- Menus (vMenu-style API from src/core/ui/menu.lua)
-- ---------------------------------------------------------------------------
local NO_PERMISSION = 'You do not have permission to use this.'

local listMenu = nil
local playerMenu = nil
local playerTarget = nil      -- { id, name } shown in playerMenu
local spectateItem, teleportItem, teleportVehItem, bringItem, gpsItem

local function MenuShowing(menu)
    return menu ~= nil and MenuController:GetCurrentMenu() == menu
end

-- Rebuild the player list, keeping the highlight on the same row.
local function RebuildList()
    if not listMenu then return end
    local old = listMenu:GetMenuItems()[listMenu._currentIndex]
    local keep = old and old.ItemData

    listMenu:ClearMenuItems()

    if spec then
        local stop = MenuItem:New('Stop spectating', 'Go back to where you were.')
        stop.Label = spec.name
        stop.ItemData = 'stop'
        listMenu:AddMenuItem(stop)
    end

    if players == nil then
        local loading = MenuItem:New('Loading players...')
        loading.Enabled = false
        listMenu:AddMenuItem(loading)
    elseif players == false then
        local failed = MenuItem:New('Could not load the player list')
        failed.Enabled = false
        listMenu:AddMenuItem(failed)
    else
        local me = myServerId()
        for _, p in ipairs(players) do
            local item
            if p.id == me then
                item = MenuItem:New(p.name, 'This is you.')
                item.Label = 'You'
                item.Enabled = false
            else
                item = MenuItem:New(p.name, 'Spectate, teleport to, or bring this player.')
                item.Label = 'ID ' .. p.id
                MenuController:BindMenuItem(listMenu, playerMenu, item)
            end
            item.ItemData = p.id
            listMenu:AddMenuItem(item)
        end
    end

    listMenu.MenuSubtitle = type(players) == 'table' and ('%d online'):format(#players) or 'Players'

    -- keep the highlight on the same player / row
    for i, item in ipairs(listMenu:GetMenuItems()) do
        if keep ~= nil and item.ItemData == keep then
            listMenu._currentIndex = i
            listMenu.CurrentIndex = i
            break
        end
    end
end

local function AddGated(menu, item, feature)
    if NVA.HasAccess(feature) then
        menu:AddMenuItem(item)
        return item
    end
    if Config.Menu.lockedButtons == 'disable' then
        item.Description = NO_PERMISSION
        item.Enabled = false
        menu:AddMenuItem(item)
    end
    return nil
end

local function RebuildPlayerMenu()
    if not playerMenu or not playerTarget then return end
    playerMenu:ClearMenuItems()
    playerMenu.MenuTitle = playerTarget.name
    playerMenu.MenuSubtitle = ('Server ID %d'):format(playerTarget.id)

    local watching = (spec ~= nil and spec.target == playerTarget.id) or pendingSpectate == playerTarget.id
    spectateItem = AddGated(playerMenu, MenuCheckboxItem:New('Spectate',
        'Watch this player. Your own character is hidden until you stop.', watching), FEATURE.spectate)
    teleportItem = AddGated(playerMenu, MenuItem:New('Teleport to player',
        'Teleport to where this player is.'), FEATURE.teleport_to)
    teleportVehItem = AddGated(playerMenu, MenuItem:New('Teleport into vehicle',
        "Teleport into a free seat of this player's vehicle."), FEATURE.teleport_vehicle)
    bringItem = AddGated(playerMenu, MenuItem:New('Bring player',
        'Teleport this player to you.'), FEATURE.bring)
    gpsItem = AddGated(playerMenu, MenuItem:New('Set GPS route',
        "Put a waypoint where this player is right now. It doesn't follow them."), FEATURE.gps)
end

-- Bring the menus up to date with the current state and redraw the one showing.
local function refreshMenus()
    if MenuShowing(listMenu) then
        RebuildList()
        MenuController:Render(true)
    elseif MenuShowing(playerMenu) and spectateItem then
        spectateItem.Checked = (spec ~= nil and playerTarget ~= nil and spec.target == playerTarget.id)
            or (playerTarget ~= nil and pendingSpectate == playerTarget.id)
        MenuController:Render(false)
    end
end

-- ---------------------------------------------------------------------------
-- Spectate
-- ---------------------------------------------------------------------------

--- Stop spectating. Without `dest` you go back to where you started;
--- with `dest` you end up there instead (teleporting while spectating).
--- Runs inside a thread (it waits).
local function stopSpectating(dest)
    if not spec then return end
    local s = spec
    spec = nil
    followToken = followToken + 1

    fadeOut()
    NetworkSetInSpectatorMode(false, 0)
    if dest then
        warp(dest)
    else
        warp(s.returnCoords, s.returnHeading)
    end
    setHidden(false)
    LocalPlayer.state:set('nva_spectating', false, true)
    DoScreenFadeIn(250)
    refreshMenus()
end

-- Keeps your hidden character under the target so they stay loaded for you
-- (OneSync only sends you players that are near your character).
local function startFollowing()
    followToken = followToken + 1
    local token = followToken

    CreateThread(function()
        while spec and token == followToken do
            if not busy then
                local ped = pedOf(spec.target)
                if ped then
                    if ped ~= spec.ped then
                        -- they respawned or loaded in again: point the camera at the new ped
                        spec.ped = ped
                        NetworkSetInSpectatorMode(true, ped)
                    end
                    spec.lostSince = nil
                    placeUnder(GetEntityCoords(ped))
                elseif not spec.lostSince then
                    -- out of range (teleported or drove off): ask the server where they are
                    spec.lostSince = GetGameTimer()
                    TriggerServerEvent('nva_menu:online_players:spectate', spec.target, false)
                elseif GetGameTimer() - spec.lostSince > LOST_MS then
                    NVA.Notify(('~r~Lost track of %s, stopped spectating.'):format(spec.name))
                    exclusive(stopSpectating)
                end
            end
            Wait(FOLLOW_MS)
        end
    end)
end

-- Start spectating (or switch to another player) once the server sent their position.
local function beginSpectate(target, name, coords)
    local first = spec == nil
    if first then
        local ped = PlayerPedId()
        spec = { returnCoords = GetEntityCoords(ped), returnHeading = GetEntityHeading(ped) }
    end
    spec.target, spec.name, spec.ped, spec.lostSince = target, name, nil, nil

    fadeOut()
    if first then
        setHidden(true)
    else
        NetworkSetInSpectatorMode(false, 0)
    end
    placeUnder(coords)

    -- wait for the target to load in around your hidden character
    local ped, deadline = pedOf(target), GetGameTimer() + 5000
    while not ped and GetGameTimer() < deadline do
        Wait(100)
        ped = pedOf(target)
    end

    if not ped then
        NVA.Notify(('~r~Could not load %s, try again.'):format(name))
        stopSpectating() -- back to where you started
        return
    end

    spec.ped = ped
    NetworkSetInSpectatorMode(true, ped)
    LocalPlayer.state:set('nva_spectating', true, true)
    DoScreenFadeIn(250)
    refreshMenus()
    if first then startFollowing() end
end

-- ---------------------------------------------------------------------------
-- Server replies
-- ---------------------------------------------------------------------------
RegisterNetEvent('nva_menu:online_players:list', function(list)
    players = type(list) == 'table' and list or false
    refreshMenus()
end)

RegisterNetEvent('nva_menu:online_players:spectateAt', function(target, name, coords)
    coords = toCoords(coords)
    if not coords then return end

    -- New position of the player we're already watching (they went out of range).
    if spec and spec.target == target and pendingSpectate ~= target then
        if not busy then placeUnder(coords) end
        return
    end

    if pendingSpectate ~= target then return end -- an old or unexpected reply
    pendingSpectate = nil

    if not exclusive(function() beginSpectate(target, tostring(name), coords) end) then
        refreshMenus() -- something else is running: flip the toggle back off
    end
end)

RegisterNetEvent('nva_menu:online_players:spectateFailed', function(target)
    if pendingSpectate ~= nil and pendingSpectate == target then
        pendingSpectate = nil
        refreshMenus() -- flip the toggle back off
    elseif spec and spec.target == target then
        exclusive(stopSpectating) -- the server can't find them either (left, or perms removed)
    end
end)

-- Sent by the server for "Teleport to player" (to you) and "Bring player" (to the target).
RegisterNetEvent('nva_menu:online_players:teleport', function(coords, broughtBy)
    coords = toCoords(coords)
    if not coords then return end

    whenFree(function()
        if spec then
            stopSpectating(coords) -- end spectating at the destination instead of going back
        else
            fadeOut()
            warp(coords)
            DoScreenFadeIn(250)
        end
        if type(broughtBy) == 'string' then
            NVA.Notify(('%s brought you to them.'):format(broughtBy))
        end
    end)
end)

-- Teleport Into Player Vehicle (C# vMenu): go to the player first (the vehicle only exists on
-- this PC once we are near it), then sit in the first free seat.
RegisterNetEvent('nva_menu:online_players:teleportIntoVehicle', function(coords, netId)
    coords = toCoords(coords)
    netId = tonumber(netId)
    if not coords or not netId then return end

    whenFree(function()
        if spec then
            stopSpectating(coords)
        else
            fadeOut()
            warp(coords)
        end
        local veh, deadline = 0, GetGameTimer() + 5000
        repeat
            if NetworkDoesNetworkIdExist(netId) then veh = NetworkGetEntityFromNetworkId(netId) end
            if veh == 0 then Wait(100) end
        until veh ~= 0 or GetGameTimer() > deadline

        local seated = false
        if veh ~= 0 and DoesEntityExist(veh) then
            for seat = -1, GetVehicleMaxNumberOfPassengers(veh) - 1 do
                if IsVehicleSeatFree(veh, seat) then
                    TaskWarpPedIntoVehicle(PlayerPedId(), veh, seat)
                    seated = true
                    break
                end
            end
        end
        DoScreenFadeIn(250)
        if not seated then
            NVA.Notify(veh == 0 and '~r~Could not find that vehicle.~s~ You were teleported next to the player.'
                or '~r~That vehicle has no free seat.~s~ You were teleported next to it.')
        end
    end)
end)

-- GPS route (C# vMenu's Toggle GPS, simplified): a waypoint where the player is right now.
RegisterNetEvent('nva_menu:online_players:gps', function(coords, name)
    coords = toCoords(coords)
    if not coords then return end
    SetNewWaypoint(coords.x, coords.y)
    NVA.Notify(('GPS route set to where ~b~%s~s~ is now.'):format(tostring(name)))
end)

-- ---------------------------------------------------------------------------
-- Menu actions
-- ---------------------------------------------------------------------------
local function OnSpectateToggle(p, checked)
    if not NVA.HasAccess(FEATURE.spectate) then return end
    if checked then
        if spec and spec.target == p.id then return end
        pendingSpectate = p.id
        TriggerServerEvent('nva_menu:online_players:spectate', p.id, true)
        SetTimeout(REPLY_MS, function()
            if pendingSpectate == p.id then
                pendingSpectate = nil
                refreshMenus()
            end
        end)
    elseif spec and spec.target == p.id then
        if not exclusive(stopSpectating) then refreshMenus() end
    else
        pendingSpectate = nil
        refreshMenus()
    end
end

local function BuildMenus()
    if listMenu then return listMenu end

    listMenu = Menu:New('Online Players', 'Players')
    playerMenu = Menu:New('Player', '')
    MenuController:AddMenu(listMenu)
    MenuController:AddMenu(playerMenu)
    playerMenu.ParentMenu = listMenu

    -- Every time the list shows: ask the server for a fresh list.
    listMenu.OnMenuOpen = function()
        RebuildList()
        TriggerServerEvent('nva_menu:online_players:requestList')
    end

    listMenu.OnItemSelect = function(_, item)
        if item.ItemData == 'stop' then
            exclusive(stopSpectating)
            return
        end
        local p = type(item.ItemData) == 'number' and findPlayer(item.ItemData)
        if p and p.id ~= myServerId() then
            playerTarget = { id = p.id, name = p.name }
            RebuildPlayerMenu() -- the menu opens right after this (bound to the row)
        end
    end

    playerMenu.OnCheckboxChange = function(_, item, _, checked)
        if item == spectateItem and playerTarget then
            OnSpectateToggle(playerTarget, checked)
        end
    end

    playerMenu.OnItemSelect = function(_, item)
        if not playerTarget then return end
        if item == teleportItem and NVA.HasAccess(FEATURE.teleport_to) then
            TriggerServerEvent('nva_menu:online_players:teleportTo', playerTarget.id)
        elseif item == bringItem and NVA.HasAccess(FEATURE.bring) then
            TriggerServerEvent('nva_menu:online_players:bring', playerTarget.id)
        elseif item == teleportVehItem and NVA.HasAccess(FEATURE.teleport_vehicle) then
            TriggerServerEvent('nva_menu:online_players:teleportIntoVehicle', playerTarget.id)
        elseif item == gpsItem and NVA.HasAccess(FEATURE.gps) then
            TriggerServerEvent('nva_menu:online_players:gps', playerTarget.id)
        end
    end

    return listMenu
end

-- ---------------------------------------------------------------------------
-- Restarts
-- ---------------------------------------------------------------------------

-- A restart while spectating must not leave you hidden under the map.
AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not spec then return end
    local c = spec.returnCoords
    spec = nil
    followToken = followToken + 1
    NetworkSetInSpectatorMode(false, 0)
    SetEntityCoords(PlayerPedId(), c.x, c.y, c.z, false, false, false, false)
    setHidden(false)
    LocalPlayer.state:set('nva_spectating', false, true)
    DoScreenFadeIn(0)
end)

if LocalPlayer.state.nva_spectating then
    LocalPlayer.state:set('nva_spectating', false, true) -- left over from before a restart
end

NVA.RegisterButton({
    id = 'online_players',
    label = 'Online Players',
    description = 'Spectate, teleport to, bring, or set a GPS route to players.',
    order = 1,
    menu = BuildMenus,
})
