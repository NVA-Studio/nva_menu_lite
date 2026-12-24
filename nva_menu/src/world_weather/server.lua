-- World & Weather (server): the time and weather every player sees.
-- Based on the time / weather part of vMenu-lua's server/main.lua (by normal88,
-- a Lua rewrite of vMenu by Tom Grobbe). Modified for nva_menu: nva permissions,
-- input checks, a clock that actually runs, and dynamic weather that changes.
-- See CREDITS.md.

local World = Config.World or {}
local MINUTE_MS = tonumber(World.minuteDuration) or 2000          -- real ms per in-game minute (GTA default: 2000)
local DYNAMIC_MS = (tonumber(World.dynamicWeatherMinutes) or 10) * 60000

ServerTime = {
    Hours = tonumber(World.startHour) or 9,
    Minutes = 0,
    Frozen = World.freezeTime == true,
}

ServerWeather = {
    CurrentWeather = World.startWeather or 'CLEAR',
    DynamicEnabled = World.dynamicWeather ~= false,
    SnowEnabled = false,
    BlackoutEnabled = false,
    VehicleBlackoutEnabled = false,
}

local VALID_WEATHER = {
    EXTRASUNNY = true, CLEAR = true, NEUTRAL = true, SMOG = true, FOGGY = true, OVERCAST = true,
    CLOUDS = true, CLEARING = true, RAIN = true, THUNDER = true, SNOW = true, BLIZZARD = true,
    SNOWLIGHT = true, XMAS = true, HALLOWEEN = true,
}

-- What dynamic weather picks from (repeats = more likely)
local DYNAMIC_POOL = {
    'EXTRASUNNY', 'CLEAR', 'CLEAR', 'CLEAR', 'CLOUDS', 'CLOUDS', 'OVERCAST', 'SMOG',
    'FOGGY', 'CLEARING', 'RAIN', 'NEUTRAL',
}

local PRESET_HOURS = { [0] = true, [3] = true, [6] = true, [9] = true, [12] = true, [15] = true, [18] = true, [21] = true }

local function log(msg)
    print('[nva_menu_lite] ' .. msg)
end

local function nameOf(src)
    return ('%s (%s)'):format(GetPlayerName(src) or '?', tostring(src))
end

-- With qb-weathersync or Renewed-Weathersync (NVA.WorldMode() == 'qb') the menu's changes go to it, and
-- the menu shows its state. Both answer qb-weathersync's exports (Renewed provides 'qb-weathersync').
local QB = 'qb-weathersync'

--- Renewed-Weathersync runs its own forecast: dynamic weather can't be switched from here.
local function IsRenewed() return NVA.WorldScript() == 'Renewed-Weathersync' end

local function QbCall(fn, ...)
    local args = { ... }
    local ok, a, b = pcall(function() return exports[QB][fn](exports[QB], table.unpack(args)) end)
    if ok then return a, b end
end

local function ReadQb()
    local h, m = QbCall('getTime')
    if tonumber(h) then ServerTime.Hours, ServerTime.Minutes = tonumber(h), tonumber(m) or 0 end
    local frozen = QbCall('getTimeFreezeState')
    if frozen ~= nil then ServerTime.Frozen = frozen == true end
    local weather = QbCall('getWeatherState')
    if type(weather) == 'string' then ServerWeather.CurrentWeather = weather end
    if not IsRenewed() then
        local dynamic = QbCall('getDynamicWeather')
        if dynamic ~= nil then ServerWeather.DynamicEnabled = dynamic == true end
    end
    local blackout = QbCall('getBlackoutState')
    if blackout ~= nil then ServerWeather.BlackoutEnabled = blackout == true end
    ServerWeather.SnowEnabled, ServerWeather.VehicleBlackoutEnabled = false, false
end

local function SyncTime(target)
    local mode = NVA.WorldMode()
    if mode == 'off' then return end
    if mode == 'qb' then ReadQb() end
    TriggerClientEvent('nva_menu:SyncTime', target or -1, ServerTime.Hours, ServerTime.Minutes, ServerTime.Frozen)
end

local function SyncWeather(target)
    local mode = NVA.WorldMode()
    if mode == 'off' then return end
    if mode == 'qb' then ReadQb() end
    TriggerClientEvent('nva_menu:SyncWeather', target or -1, ServerWeather.CurrentWeather, ServerWeather.DynamicEnabled,
        ServerWeather.SnowEnabled, ServerWeather.BlackoutEnabled, ServerWeather.VehicleBlackoutEnabled)
end

local function Allowed(src, ...)
    if not NVA.HasAccess(src, 'world_weather') then return false end
    for _, feature in ipairs({ ... }) do
        if NVA.HasAccess(src, feature) then return true end
    end
    return false
end

local function Deny(src)
    NVA.NotifyPlayer(src, '~r~You do not have permission to do that.')
end

-- simple per-player limit for the "send me the current state" requests
local lastSync = {}
local function SyncLimited(src)
    local now = GetGameTimer()
    if lastSync[src] and now - lastSync[src] < 1000 then return true end
    lastSync[src] = now
    return false
end

-- ---------------------------------------------------------------------------
-- Time
-- ---------------------------------------------------------------------------
RegisterNetEvent('nva_menu:UpdateServerTime', function(hours, minutes)
    local src = source
    hours = math.max(0, math.min(23, math.floor(tonumber(hours) or 12)))
    minutes = math.max(0, math.min(59, math.floor(tonumber(minutes) or 0)))

    local isPreset = minutes == 0 and PRESET_HOURS[hours]
    if not (Allowed(src, 'time_of_day') or (isPreset and Allowed(src, 'time_presets'))) then
        return Deny(src)
    end

    ServerTime.Hours, ServerTime.Minutes = hours, minutes
    if NVA.WorldMode() == 'qb' then QbCall('setTime', hours, minutes) end
    log(('%s set the time to %02d:%02d'):format(nameOf(src), hours, minutes))
    SyncTime()
end)

RegisterNetEvent('nva_menu:FreezeServerTime', function(freeze)
    local src = source
    if not Allowed(src, 'freeze_time') then return Deny(src) end

    ServerTime.Frozen = freeze == true
    if NVA.WorldMode() == 'qb' then QbCall('setTimeFreeze', ServerTime.Frozen) end
    log(('%s %s the time'):format(nameOf(src), ServerTime.Frozen and 'froze' or 'unfroze'))
    SyncTime()
end)

RegisterNetEvent('nva_menu:RequestTimeSync', function()
    local src = source
    if SyncLimited(src) then return end
    SyncTime(src)
end)

-- the clock: one in-game minute every MINUTE_MS, sent to everyone
CreateThread(function()
    while true do
        Wait(MINUTE_MS)
        if NVA.WorldMode() == 'nva' and not ServerTime.Frozen then
            ServerTime.Minutes = ServerTime.Minutes + 1
            if ServerTime.Minutes >= 60 then
                ServerTime.Minutes = 0
                ServerTime.Hours = (ServerTime.Hours + 1) % 24
            end
            SyncTime()
        end
    end
end)

-- ---------------------------------------------------------------------------
-- Weather
-- ---------------------------------------------------------------------------
RegisterNetEvent('nva_menu:UpdateServerWeather', function(weather, dynamicEnabled, snowEnabled)
    local src = source
    if not Allowed(src, 'weather') then return Deny(src) end

    if type(weather) == 'string' and VALID_WEATHER[weather:upper()] then
        ServerWeather.CurrentWeather = weather:upper()
    end
    if type(dynamicEnabled) == 'boolean' then ServerWeather.DynamicEnabled = dynamicEnabled end
    if type(snowEnabled) == 'boolean' then ServerWeather.SnowEnabled = snowEnabled end
    if NVA.WorldMode() == 'qb' then
        QbCall('setWeather', ServerWeather.CurrentWeather)
        if not IsRenewed() then QbCall('setDynamicWeather', ServerWeather.DynamicEnabled) end
    end

    log(('%s set the weather to %s (dynamic %s, snow %s)'):format(nameOf(src), ServerWeather.CurrentWeather,
        tostring(ServerWeather.DynamicEnabled), tostring(ServerWeather.SnowEnabled)))
    SyncWeather()
end)

RegisterNetEvent('nva_menu:UpdateServerBlackout', function(enabled)
    local src = source
    if not Allowed(src, 'blackout') then return Deny(src) end
    ServerWeather.BlackoutEnabled = enabled == true
    if NVA.WorldMode() == 'qb' then QbCall('setBlackout', ServerWeather.BlackoutEnabled) end
    log(('%s turned the blackout %s'):format(nameOf(src), ServerWeather.BlackoutEnabled and 'on' or 'off'))
    SyncWeather()
end)

RegisterNetEvent('nva_menu:UpdateServerVehicleBlackout', function(enabled)
    local src = source
    if not Allowed(src, 'blackout') then return Deny(src) end
    ServerWeather.VehicleBlackoutEnabled = enabled == true
    log(('%s turned the vehicle light blackout %s'):format(nameOf(src), ServerWeather.VehicleBlackoutEnabled and 'on' or 'off'))
    SyncWeather()
end)

RegisterNetEvent('nva_menu:RequestWeatherSync', function()
    local src = source
    if SyncLimited(src) then return end
    SyncWeather(src)
end)

-- dynamic weather: a new weather every few minutes
CreateThread(function()
    while true do
        Wait(DYNAMIC_MS)
        if NVA.WorldMode() == 'nva' and ServerWeather.DynamicEnabled then
            local nextWeather = ServerWeather.CurrentWeather
            for _ = 1, 5 do
                nextWeather = DYNAMIC_POOL[math.random(#DYNAMIC_POOL)]
                if nextWeather ~= ServerWeather.CurrentWeather then break end
            end
            ServerWeather.CurrentWeather = nextWeather
            SyncWeather()
        end
    end
end)

-- ---------------------------------------------------------------------------
-- New players get the current state right away
-- ---------------------------------------------------------------------------
AddEventHandler('playerJoining', function()
    local src = source
    SyncTime(src)
    SyncWeather(src)
end)

AddEventHandler('playerDropped', function()
    lastSync[source] = nil
end)
