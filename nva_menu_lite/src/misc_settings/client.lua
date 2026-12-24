-- Misc Settings (client): Show Coordinates, Location Display, Hide HUD.
-- Logic from vMenu-lua (client/menus/MiscSettings.lua) by normal88, a Lua rewrite of vMenu
-- by Tom Grobbe (see CREDITS.md). Changed for nva_menu: only these three settings; the text
-- is drawn through nva_lib (exports.nva_lib:SetHudText) instead of GTA screen text; the zone
-- shows its readable name; each setting is saved per player in KVP through NVA.Prefs.

local menu = nil

local SETTINGS = {
    { key = 'showCoordinates', feature = 'show_coordinates', label = 'Show Coordinates',
      description = 'Show your current coordinates and heading at the top of the screen.' },
    { key = 'showLocation', feature = 'location_display', label = 'Location Display',
      description = 'Show the street and area you are in at the top of the screen.' },
    { key = 'hideHud', feature = 'hide_hud', label = 'Hide HUD',
      description = 'Hide the GTA HUD and the minimap.' },
}

local function IsOn(key, feature)
    return NVA.Prefs.Get(key) == true and NVA.HasAccess(feature)
end

local function ZoneLabel(pos)
    local zone = GetNameOfZone(pos.x, pos.y, pos.z)
    local label = GetLabelText(zone)
    if not label or label == '' or label == 'NULL' then return zone end
    return label
end

local function StreetLabel(pos)
    local streetHash, crossingHash = GetStreetNameAtCoord(pos.x, pos.y, pos.z)
    local street = GetStreetNameFromHashKey(streetHash)
    local crossing = crossingHash and crossingHash ~= 0 and GetStreetNameFromHashKey(crossingHash) or ''
    if crossing ~= '' then return street .. ' / ' .. crossing end
    return street
end

-- Coordinates and location: refreshed 5 times a second, drawn by nva_lib.
CreateThread(function()
    local shownCoords, shownLocation = false, false
    while true do
        local showCoords = IsOn('showCoordinates', 'show_coordinates')
        local showLocation = IsOn('showLocation', 'location_display')
        if showCoords or showLocation then
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)
            if showLocation then
                exports.nva_lib:SetHudText('nva_menu:location',
                    ('~y~%s~s~ | ~b~%s'):format(StreetLabel(pos), ZoneLabel(pos)), 1)
            end
            if showCoords then
                exports.nva_lib:SetHudText('nva_menu:coords',
                    ('X: ~y~%.2f~s~  Y: ~y~%.2f~s~  Z: ~y~%.2f~s~  H: ~y~%.1f'):format(pos.x, pos.y, pos.z, GetEntityHeading(ped)), 2)
            end
        end
        if shownLocation and not showLocation then exports.nva_lib:SetHudText('nva_menu:location', nil) end
        if shownCoords and not showCoords then exports.nva_lib:SetHudText('nva_menu:coords', nil) end
        shownCoords, shownLocation = showCoords, showLocation
        Wait((showCoords or showLocation) and 200 or 500)
    end
end)

-- Hide HUD: the game needs this every frame.
CreateThread(function()
    while true do
        if IsOn('hideHud', 'hide_hud') then
            HideHudAndRadarThisFrame()
            Wait(0)
        else
            Wait(250)
        end
    end
end)

local function BuildMenu()
    if menu then return menu end
    menu = Menu:New('Misc Settings', 'Saved on your PC')
    MenuController:AddMenu(menu)

    local items = {}
    for _, s in ipairs(SETTINGS) do
        if NVA.HasAccess(s.feature) then
            local item = MenuCheckboxItem:New(s.label, s.description, NVA.Prefs.Get(s.key) == true)
            item.ItemData = s.key
            items[#items + 1] = item
            menu:AddMenuItem(item)
        end
    end

    menu.OnMenuOpen = function()
        for _, item in ipairs(items) do item.Checked = NVA.Prefs.Get(item.ItemData) == true end
    end
    menu.OnCheckboxChange = function(_, item, _, checked)
        if item.ItemData then NVA.Prefs.Set(item.ItemData, checked) end
    end
    return menu
end

NVA.RegisterButton({
    id = 'misc_settings',
    label = 'Misc Settings',
    description = 'Show coordinates, location display and hide HUD. Saved on your PC.',
    order = 6,
    menu = BuildMenu,
})
