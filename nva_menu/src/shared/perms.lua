-- Shared permission logic.
-- Server: real checks (ACE, Discord ID, Discord role).
-- Client: reads the map the server sent. This only decides what the UI shows;
-- every action must be re-checked on the server with NVA.HasAccess(src, feature).

NVA = NVA or {}

-- Weather / time scripts that keep the clock themselves (Config.World.sync = 'auto')
local WEATHER_SCRIPTS = {
    'qb-weathersync', 'qbx_weathersync', 'Renewed-Weathersync', 'cd_easytime', 'vSync',
    'esx_weathersync', 'av_weather', 'weathersync',
}

local function Running(name)
    local state = GetResourceState(name)
    return state == 'started' or state == 'starting'
end

--- The running weather script that takes qb-weathersync's exports, if any. Renewed-Weathersync (Qbox's)
--- provides qb-weathersync and answers the same exports.
function NVA.WorldScript()
    if Running('qb-weathersync') then return 'qb-weathersync' end
    if Running('Renewed-Weathersync') then return 'Renewed-Weathersync' end
end

--- Who keeps the time and weather:
--- 'nva' = nva_menu, 'qb' = qb-weathersync or Renewed-Weathersync (the menu tells it what to do),
--- 'off' = another script (menu hidden).
function NVA.WorldMode()
    local sync = Config.World and Config.World.sync
    if sync == true then return 'nva' end
    if sync == false then return 'off' end
    if NVA.WorldScript() then return 'qb' end
    for _, name in ipairs(WEATHER_SCRIPTS) do
        if Running(name) then return 'off' end
    end
    return 'nva'
end

--- nva_menu sets the clock and weather on this client itself.
function NVA.WorldSyncEnabled() return NVA.WorldMode() == 'nva' end

--- The Weather and Time menus are shown.
function NVA.WorldMenuEnabled() return NVA.WorldMode() ~= 'off' end

local function toList(value)
    if value == nil or value == false then return {} end
    if type(value) == 'table' then return value end
    return { value }
end

--- Returns false if the feature is open to everyone, otherwise { ace = {}, discord = {} }.
function NVA.GetPerm(featureId)
    local feature = Config.Features[featureId]
    local perm = feature and feature.perm

    if not perm then return false end
    if perm == true then
        return { ace = { 'nva.' .. featureId }, discord = {} }
    end
    if type(perm) ~= 'table' then return false end

    return { ace = toList(perm.ace), discord = toList(perm.discord) }
end

function NVA.IsRestricted(featureId)
    return Config.Perms.enabled and NVA.GetPerm(featureId) ~= false
end

-- ---------------------------------------------------------------------------
-- Server
-- ---------------------------------------------------------------------------
if IsDuplicityVersion() then
    local function buildContext(src)
        local ctx = { src = src, discord = {}, roles = nil }
        for _, identifier in ipairs(GetPlayerIdentifiers(src)) do
            local id = identifier:match('^discord:(%d+)$')
            if id then ctx.discord[id] = true end
        end
        return ctx
    end

    -- Roles are only fetched if a role check is actually needed, once per request.
    local function getRoles(ctx)
        if ctx.roles then return ctx.roles end
        ctx.roles = {}

        local provider = Config.Perms.discordRoleProvider
        if type(provider) == 'function' then
            local ok, result = pcall(provider, ctx.src)
            if ok and type(result) == 'table' then
                for _, role in pairs(result) do
                    ctx.roles[tostring(role)] = true
                end
            elseif not ok then
                print(('[nva_menu_lite] discordRoleProvider error: %s'):format(tostring(result)))
            end
        end
        return ctx.roles
    end

    function NVA.HasAccess(src, featureId, ctx)
        if not Config.Perms.enabled then return true end

        local perm = NVA.GetPerm(featureId)
        if not perm then return true end

        if Config.Perms.allAce and IsPlayerAceAllowed(src, Config.Perms.allAce) then
            return true
        end

        -- Old vMenu ACE names (vMenu.Everything, vMenu.PlayerOptions.God, ...), see src/shared/vmenu_perms.lua
        if Config.Perms.vmenuAces then
            if IsPlayerAceAllowed(src, 'vMenu.Everything') then return true end
            local compat = NVA.VMENU_ACES and NVA.VMENU_ACES[featureId]
            if compat then
                for _, node in ipairs(compat) do
                    if IsPlayerAceAllowed(src, node) then return true end
                end
            end
        end

        for _, node in ipairs(perm.ace) do
            if IsPlayerAceAllowed(src, node) then return true end
        end

        if #perm.discord > 0 then
            ctx = ctx or buildContext(src)
            for _, entry in ipairs(perm.discord) do
                entry = tostring(entry)
                local roleId = entry:match('^role:(%d+)$')
                if roleId then
                    if getRoles(ctx)[roleId] then return true end
                else
                    local userId = entry:match('^discord:(%d+)$') or entry:match('^(%d+)$')
                    if userId and ctx.discord[userId] then return true end
                end
            end
        end

        return false
    end

    function NVA.GetAccessMap(src)
        local ctx = buildContext(src)
        local map = {}
        for featureId in pairs(Config.Features) do
            map[featureId] = NVA.HasAccess(src, featureId, ctx)
        end
        return map
    end

    exports('HasAccess', function(src, featureId)
        return NVA.HasAccess(src, featureId)
    end)

-- ---------------------------------------------------------------------------
-- Client
-- ---------------------------------------------------------------------------
else
    NVA.access = {}

    function NVA.HasAccess(featureId)
        if not NVA.IsRestricted(featureId) then return true end
        return NVA.access[featureId] == true
    end
end