-- Misc Options (server): permission check for the area clears, then every
-- player's game clears the same spot (each game can only delete what it controls).

local COOLDOWN_MS = 3000
local lastClear = {}

local FEATURE = { ai = 'clear_ai', area = 'clear_area' }
local LABEL = { ai = 'AI & debris', area = 'the area' }

RegisterNetEvent('nva_menu:misc:clear', function(kind)
    local src = source
    local feature = FEATURE[kind]
    if not feature then return end

    if not (NVA.HasAccess(src, 'misc_options') and NVA.HasAccess(src, feature)) then
        NVA.NotifyPlayer(src, '~r~You do not have permission to do that.')
        return
    end

    local now = GetGameTimer()
    if lastClear[src] and now - lastClear[src] < COOLDOWN_MS then
        NVA.NotifyPlayer(src, '~o~Wait a moment before clearing again.')
        return
    end
    lastClear[src] = now

    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or nil
    if not pos or (pos.x == 0.0 and pos.y == 0.0 and pos.z == 0.0) then
        NVA.NotifyPlayer(src, '~r~Could not read your position.')
        return
    end

    local radius = tonumber(Config.Clear and Config.Clear.radius) or 100.0
    TriggerClientEvent('nva_menu:misc:doClear', -1, kind, pos, radius)
    -- For scripts that keep things of their own on the ground: AddEventHandler('nva_menu:areaCleared', function(coords, radius, bucket) end)
    if kind == 'area' then TriggerEvent('nva_menu:areaCleared', pos, radius, GetPlayerRoutingBucket(src)) end
    print(('[nva_menu_lite] %s (%d) cleared %s at %.0f, %.0f, %.0f'):format(GetPlayerName(src) or '?', src, LABEL[kind], pos.x, pos.y, pos.z))
    NVA.NotifyPlayer(src, ('Cleared %s within %d m.'):format(LABEL[kind], math.floor(radius)))
end)

AddEventHandler('playerDropped', function()
    lastClear[source] = nil
end)
