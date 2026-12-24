-- Online Players (server): the player list, and the server half of
-- spectate, teleport to player and bring player.
-- Every event checks permissions again: the client menu is only a UI.
-- Reading player positions on the server needs OneSync (on by default).

local function log(msg)
    print('[nva_menu_lite] ' .. msg)
end

-- A player's name as other players see it: GTA formatting codes (~r~, ~h~, ...) removed, so nobody
-- can fake colours in menus and notifications (C# vMenu does the same with GetSafePlayerName).
local function nameOf(id)
    local name = (GetPlayerName(id) or ''):gsub('~[^~]*~', ''):gsub('^%s+', ''):gsub('%s+$', '')
    if name == '' then name = 'Player ' .. tostring(id) end
    return name
end

local function isOnline(id)
    for _, p in ipairs(GetPlayers()) do
        if tonumber(p) == id then return true end
    end
    return false
end

local function coordsOf(id)
    local ped = GetPlayerPed(id)
    if not ped or ped == 0 then return nil end
    local c = GetEntityCoords(ped)
    if c.x == 0.0 and c.y == 0.0 and c.z == 0.0 then return nil end
    return c
end

--- Permission and target checks shared by every action.
--- Returns the target's server id, or nil after telling the player why.
local function checkAction(src, feature, target)
    if not (NVA.HasAccess(src, 'online_players') and NVA.HasAccess(src, feature)) then
        NVA.NotifyPlayer(src, '~r~You do not have permission to do that.')
        return nil
    end
    target = tonumber(target)
    if not target or not isOnline(target) then
        NVA.NotifyPlayer(src, '~r~That player is not online anymore.')
        return nil
    end
    if target == src then
        NVA.NotifyPlayer(src, '~r~You cannot do that to yourself.')
        return nil
    end
    return target
end

RegisterNetEvent('nva_menu:online_players:requestList', function()
    local src = source
    if not NVA.HasAccess(src, 'online_players') then
        TriggerClientEvent('nva_menu:online_players:list', src, nil)
        return
    end

    local list = {}
    for _, p in ipairs(GetPlayers()) do
        local id = tonumber(p)
        list[#list + 1] = { id = id, name = nameOf(id) }
    end
    table.sort(list, function(a, b) return a.id < b.id end)

    TriggerClientEvent('nva_menu:online_players:list', src, list)
end)

-- Spectate: send the spectator the target's position, so their client can
-- move close enough for the target to load in. `firstTime` is only for the log.
RegisterNetEvent('nva_menu:online_players:spectate', function(target, firstTime)
    local src = source
    local requested = target
    target = checkAction(src, 'spectate', target)
    local coords = target and coordsOf(target)

    if not coords then
        if target then NVA.NotifyPlayer(src, '~r~Could not find that player\'s position.') end
        TriggerClientEvent('nva_menu:online_players:spectateFailed', src, requested)
        return
    end

    if firstTime then
        log(('%s (%d) started spectating %s (%d)'):format(nameOf(src), src, nameOf(target), target))
    end
    TriggerClientEvent('nva_menu:online_players:spectateAt', src, target, nameOf(target), coords)
end)

RegisterNetEvent('nva_menu:online_players:teleportTo', function(target)
    local src = source
    target = checkAction(src, 'teleport_to_player', target)
    if not target then return end

    -- A spectating player's real character is hidden under the map.
    if Player(target).state.nva_spectating then
        NVA.NotifyPlayer(src, '~r~That player is spectating someone right now, try again later.')
        return
    end

    local coords = coordsOf(target)
    if not coords then
        NVA.NotifyPlayer(src, '~r~Could not find that player\'s position.')
        return
    end

    log(('%s (%d) teleported to %s (%d)'):format(nameOf(src), src, nameOf(target), target))
    TriggerClientEvent('nva_menu:online_players:teleport', src, coords)
end)

RegisterNetEvent('nva_menu:online_players:bring', function(target)
    local src = source
    target = checkAction(src, 'bring_player', target)
    if not target then return end

    if Player(src).state.nva_spectating then
        NVA.NotifyPlayer(src, '~r~Stop spectating before you bring someone.')
        return
    end

    local coords = coordsOf(src)
    if not coords then
        NVA.NotifyPlayer(src, '~r~Could not read your own position.')
        return
    end

    log(('%s (%d) brought %s (%d)'):format(nameOf(src), src, nameOf(target), target))
    TriggerClientEvent('nva_menu:online_players:teleport', target, coords, nameOf(src))
    NVA.NotifyPlayer(src, ('Brought %s to you.'):format(nameOf(target)))
end)

-- Teleport Into Player Vehicle: the client goes to the player, then sits in a free seat.
RegisterNetEvent('nva_menu:online_players:teleportIntoVehicle', function(target)
    local src = source
    target = checkAction(src, 'teleport_into_vehicle', target)
    if not target then return end

    if Player(target).state.nva_spectating then
        NVA.NotifyPlayer(src, '~r~That player is spectating someone right now, try again later.')
        return
    end
    local veh = GetVehiclePedIsIn(GetPlayerPed(target), false)
    if veh == 0 then
        NVA.NotifyPlayer(src, '~r~That player is not in a vehicle.')
        return
    end
    local coords = coordsOf(target)
    if not coords then
        NVA.NotifyPlayer(src, '~r~Could not find that player\'s position.')
        return
    end

    log(('%s (%d) teleported into the vehicle of %s (%d)'):format(nameOf(src), src, nameOf(target), target))
    TriggerClientEvent('nva_menu:online_players:teleportIntoVehicle', src, coords, NetworkGetNetworkIdFromEntity(veh))
end)

-- GPS route: the player's position right now (they may be too far away for the client to see).
RegisterNetEvent('nva_menu:online_players:gps', function(target)
    local src = source
    target = checkAction(src, 'player_gps', target)
    if not target then return end
    local coords = coordsOf(target)
    if not coords then
        NVA.NotifyPlayer(src, '~r~Could not find that player\'s position.')
        return
    end
    TriggerClientEvent('nva_menu:online_players:gps', src, coords, nameOf(target))
end)
