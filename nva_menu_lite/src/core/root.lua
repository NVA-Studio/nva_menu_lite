-- Client core: root menu, F1 + noclip keys, permissions from the server,
-- and the player's own preferences (saved on their PC with KVP).
--
-- Button folders register their root button:
--   NVA.RegisterButton({ id, label, description, order, menu = function() return someMenu end })
-- `id` must be the Config.Features key of that section. `menu` returns a Menu
-- (built with the vMenu-style API in src/core/ui/menu.lua).

NVA = NVA or {}

local NO_PERMISSION = 'You do not have permission to use this.'

-- ---------------------------------------------------------------------------
-- Notifications
-- ---------------------------------------------------------------------------
function NVA.Notify(msg)
    msg = Locale and Locale.Translate(msg) or msg
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

-- Notifications sent by the server (NVA.NotifyPlayer in src/core/access.lua).
RegisterNetEvent('nva_menu:notify', function(msg)
    if type(msg) == 'string' then NVA.Notify(msg) end
end)

-- ---------------------------------------------------------------------------
-- Preferences (client-side KVP: kept on the player's PC, for every server
-- that runs this resource under the same name)
-- ---------------------------------------------------------------------------
local PREFS_KEY = 'nva_prefs'
local PREF_DEFAULTS = {
    menuLeft = Config.Menu.position == 'left',
    pedPreview = true,        -- 3D preview of saved peds / MP characters
    vehiclePreview = false,   -- 3D preview in the vehicle spawner / saved vehicles
    spawnInside = true,       -- put me in the driver seat when a vehicle spawns
    replacePrevious = true,   -- delete my last spawned vehicle when I spawn a new one
    showCoordinates = false,  -- Misc Settings: coordinates at the top of the screen
    showLocation = false,     -- Misc Settings: street and area at the top of the screen
    hideHud = false,          -- Misc Settings: hide the GTA HUD and minimap
    pvBlip = true,            -- Personal Vehicle: map blip on your personal vehicle
    defaultRadio = false,     -- Vehicle Options: tune vehicles you drive to defaultRadioStation
    defaultRadioStation = 'RADIO_01_CLASS_ROCK',
}

local prefs = {}
do
    local ok, saved = pcall(json.decode, GetResourceKvpString(PREFS_KEY) or '')
    saved = ok and type(saved) == 'table' and saved or {}
    for k, v in pairs(PREF_DEFAULTS) do
        if type(saved[k]) == type(v) then prefs[k] = saved[k] else prefs[k] = v end
    end
end

NVA.Prefs = {}

function NVA.Prefs.Get(key)
    return prefs[key]
end

function NVA.Prefs.Apply()
    MenuController:SetMenuAlignment(prefs.menuLeft and 'left' or 'right')

    -- vMenu files read these from their old Misc Settings menu
    MiscSettingsMenu = MiscSettingsMenu or {}
    MiscSettingsMenu.MPPedPreviews = prefs.pedPreview
    MiscSettingsMenu.VehiclePreviews = prefs.vehiclePreview

    if VehicleSpawnerMenu then
        VehicleSpawnerMenu.SpawnInVehicle = prefs.spawnInside
        VehicleSpawnerMenu.ReplaceVehicle = prefs.replacePrevious
    end
end

function NVA.Prefs.Set(key, value)
    if PREF_DEFAULTS[key] == nil then return end
    prefs[key] = value
    SetResourceKvp(PREFS_KEY, json.encode(prefs))
    NVA.Prefs.Apply()
end

NVA.Prefs.Apply()

-- ---------------------------------------------------------------------------
-- Root menu
-- ---------------------------------------------------------------------------
local buttons = {}
local root = nil

function NVA.RegisterButton(def)
    if type(def) ~= 'table' or not def.id or type(def.menu) ~= 'function' then
        print('[nva_menu_lite] invalid button registration (needs id and a menu function)')
        return
    end
    for i, existing in ipairs(buttons) do
        if existing.id == def.id then
            buttons[i] = def
            return
        end
    end
    buttons[#buttons + 1] = def
end

--- True if any of the given features is allowed (for hub entries).
function NVA.AnyAccess(features)
    for _, feature in ipairs(features) do
        if NVA.HasAccess(feature) then return true end
    end
    return false
end

--- Add a "→→→" entry to `menu` that opens `submenu`. Hidden or greyed out
--- (Config.Menu.lockedButtons) when `allowed` is false.
function NVA.AddLink(menu, label, description, allowed, getSubmenu)
    if not allowed then
        if Config.Menu.lockedButtons == 'disable' then
            local locked = MenuItem:New(label, NO_PERMISSION)
            locked.Enabled = false
            menu:AddMenuItem(locked)
        end
        return nil
    end
    local ok, submenu = pcall(getSubmenu)
    if not ok or not submenu then
        print(('[nva_menu_lite] could not build "%s": %s'):format(label, tostring(submenu)))
        return nil
    end
    local item = MenuItem:New(label, description)
    item.Label = '→→→'
    menu:AddMenuItem(item)
    MenuController:BindMenuItem(menu, submenu, item)
    return item
end

local function BuildRoot()
    if not root then
        root = Menu:New(Config.Menu.title, 'Main Menu')
        MenuController:AddMenu(root)
    end
    MenuController.MainMenu = root
    root:ClearMenuItems()

    local sorted = {}
    for i, b in ipairs(buttons) do sorted[i] = b end
    table.sort(sorted, function(a, b) return (a.order or 99) < (b.order or 99) end)

    for _, b in ipairs(sorted) do
        NVA.AddLink(root, b.label, b.description, NVA.HasAccess(b.id), b.menu)
    end
    return root
end

-- ---------------------------------------------------------------------------
-- Permissions from the server
-- ---------------------------------------------------------------------------
local pendingOpen = false
local pendingSince = 0
local accessReady = false

RegisterNetEvent('nva_menu:access', function(map)
    NVA.access = type(map) == 'table' and map or {}
    PermissionsManager.ArePermissionsSetup = true

    if not accessReady then
        accessReady = true
        -- restore saved player options (god mode etc.) that the player is allowed to use
        if PlayerOptionsMenu and PlayerOptionsMenu.LoadSettings then
            local ok, err = pcall(PlayerOptionsMenu.LoadSettings)
            if not ok then print('[nva_menu_lite] PlayerOptions.LoadSettings: ' .. tostring(err)) end
        end
        NVA.Prefs.Apply()
    end

    if pendingOpen then
        pendingOpen = false
        BuildRoot():OpenMenu()
    end
end)

-- Ask once after joining, so the noclip key and saved options work before
-- the menu is opened for the first time.
CreateThread(function()
    while not NetworkIsPlayerActive(PlayerId()) do Wait(500) end
    Wait(1500)
    if not accessReady then TriggerServerEvent('nva_menu:requestAccess') end
end)

-- ---------------------------------------------------------------------------
-- Keys
-- ---------------------------------------------------------------------------
function NVA.ToggleMenu()
    if GetResourceState('nva_lib') ~= 'started' then
        NVA.Notify('~r~nva_menu_lite: nva_lib is not running.')
        return
    end

    if MenuController:IsAnyMenuOpen() then
        MenuController:CloseAllMenus()
        return
    end

    if IsPauseMenuActive() or IsEntityDead(PlayerPedId()) then return end
    if pendingOpen and GetGameTimer() - pendingSince < 3000 then return end

    pendingOpen = true
    pendingSince = GetGameTimer()
    TriggerServerEvent('nva_menu:requestAccess') -- fresh permissions every time the menu opens
end

RegisterCommand(Config.Menu.command, function()
    NVA.ToggleMenu()
end, false)
RegisterKeyMapping(Config.Menu.command, Config.Menu.keyLabel, 'keyboard', Config.Menu.key)

RegisterCommand('nva_noclip', function()
    if not NVA.HasAccess('noclip') then return end
    Noclip.Toggle()
end, false)
RegisterKeyMapping('nva_noclip', Config.Noclip.keyLabel, 'keyboard', Config.Noclip.key)
