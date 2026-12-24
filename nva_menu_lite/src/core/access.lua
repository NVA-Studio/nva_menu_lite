-- Server side of the menu core: answers "what can I use?" for the client,
-- and lets server scripts send a notification to a player.

local cache = {}        -- [src] = { time = ms, map = { feature = true/false } }
local CACHE_MS = 1000   -- repeat requests inside this window reuse the last answer

RegisterNetEvent('nva_menu:requestAccess', function()
    local src = source
    local now = GetGameTimer()
    local entry = cache[src]

    -- Reuse a fresh answer instead of dropping the request, so closing and
    -- quickly reopening the menu never leaves the client waiting.
    if not entry or now - entry.time > CACHE_MS then
        entry = { time = now, map = NVA.GetAccessMap(src) }
        cache[src] = entry
    end

    TriggerClientEvent('nva_menu:access', src, entry.map)
end)

AddEventHandler('playerDropped', function()
    cache[source] = nil
end)

--- Show a notification to one player (NVA.Notify on their client).
function NVA.NotifyPlayer(src, msg)
    TriggerClientEvent('nva_menu:notify', src, msg)
end
