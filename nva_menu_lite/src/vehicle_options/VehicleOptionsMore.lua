-- More Vehicle Options (client): Anchor Boat and Default Radio Station, added to the Vehicle
-- Options menu. Written for nva_menu from C# vMenu (menus/VehicleOptions.cs) by Tom Grobbe;
-- vMenu-lua does not have them. See CREDITS.md.
-- Difference: vMenu tunes cars you spawn; this tunes every vehicle you get into as the driver.

local radioStations = nil -- { { name = 'RADIO_01_CLASS_ROCK', label = 'Los Santos Rock Radio' }, ... }

local function RadioStations()
    if radioStations then return radioStations end
    radioStations = { { name = 'OFF', label = 'Radio Off' } }
    for i = 0, GetNumUnlockedRadioStations() - 1 do
        local name = GetRadioStationName(i)
        if name and name ~= '' then
            local label = GetLabelText(name)
            if not label or label == '' or label == 'NULL' then label = name end
            radioStations[#radioStations + 1] = { name = name, label = label }
        end
    end
    return radioStations
end

local function StationIndex(name)
    for i, station in ipairs(RadioStations()) do
        if station.name == name then return i end
    end
    return 1
end

function VehicleOptionsMenu.AddExtraItems(menu)
    local anchorItem
    if NVA.HasAccess('vehicle_anchor') then
        anchorItem = MenuCheckboxItem:New('Anchor Boat',
            'Drop or raise the anchor of the boat you are driving. Only works where the boat can be anchored.', false)
        menu:AddMenuItem(anchorItem)

        local previous = menu.OnCheckboxChange -- keep Vehicle Options' own checkbox handler
        menu.OnCheckboxChange = function(m, item, index, checked)
            if item ~= anchorItem then
                if previous then return previous(m, item, index, checked) end
                return
            end
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and IsThisModelABoat(GetEntityModel(veh)) and CanAnchorBoatHere(veh) then
                SetBoatAnchor(veh, checked)
                SetBoatFrozenWhenAnchored(veh, checked)
                Notify.Success('Anchor ' .. (checked and '~g~dropped' or '~r~raised') .. '~s~.')
            elseif checked then
                item.Checked = false
                Notify.Error('You need to be driving a boat, somewhere it can be anchored.')
            end
        end
    end

    if NVA.HasAccess('vehicle_default_radio') then
        local radioMenu = Menu:New('Vehicle Options', 'Default Radio Station')
        MenuController:AddMenu(radioMenu)
        local toggle = MenuCheckboxItem:New('Enable Default Radio Station',
            'Tune every vehicle you get into as the driver to the station below. Saved on your PC.',
            NVA.Prefs.Get('defaultRadio') == true)
        local labels = {}
        for i, station in ipairs(RadioStations()) do labels[i] = station.label end
        local list = MenuListItem:New('Station', labels, StationIndex(NVA.Prefs.Get('defaultRadioStation')),
            'The station to use. Saved on your PC.')
        radioMenu:AddMenuItem(toggle)
        radioMenu:AddMenuItem(list)
        radioMenu.OnCheckboxChange = function(_, item, _, checked)
            if item == toggle then NVA.Prefs.Set('defaultRadio', checked) end
        end
        radioMenu.OnListIndexChange = function(_, item, _, newIndex)
            local station = RadioStations()[newIndex]
            if item == list and station then NVA.Prefs.Set('defaultRadioStation', station.name) end
        end
        NVA.AddLink(menu, 'Default Radio Station', 'Pick a radio station that every vehicle you drive starts on.',
            true, function() return radioMenu end)
    end
end

-- Tune each vehicle once when you get into its driver seat.
CreateThread(function()
    local lastVehicle = 0
    while true do
        Wait(500)
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh == 0 then
            lastVehicle = 0
        elseif veh ~= lastVehicle and GetPedInVehicleSeat(veh, -1) == ped then
            lastVehicle = veh
            if NVA.Prefs.Get('defaultRadio') == true and NVA.HasAccess('vehicle_default_radio') then
                SetVehRadioStation(veh, NVA.Prefs.Get('defaultRadioStation'))
            end
        end
    end
end)
