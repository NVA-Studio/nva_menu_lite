-- Personal Vehicle (client): make the vehicle you are driving your personal vehicle, then
-- control it from the menu even when you are not in it.
-- Logic from vMenu-lua (client/menus/PersonalVehicle.lua) by normal88 and C# vMenu
-- (menus/PersonalVehicle.cs: network control before each action, kicking passengers through
-- the server) by Tom Grobbe; see CREDITS.md. Changed for nva_menu: only the actions below;
-- the server remembers which vehicle is yours and only kicks from that one; a vehicle that
-- is destroyed, deleted or out of range is cleared with a message (the server says which).

local PV = { vehicle = nil, netId = nil, name = nil, blip = nil }
local menu = nil
local setItem, engineItem, lightsItem, lockItem, unlockItem, hornItem, kickItem, blipItem
local statusPending = false
local LIGHT_MODES = { { label = 'Force On', mode = 2 }, { label = 'Force Off', mode = 1 }, { label = 'Reset', mode = 0 } }

local function RemoveBlipIfAny()
    if PV.blip and DoesBlipExist(PV.blip) then RemoveBlip(PV.blip) end
    PV.blip = nil
end

-- True while this PC can still see the vehicle (it stops existing here when deleted or out of range)
local function IsHere(veh)
    return DoesEntityExist(veh) and NetworkDoesNetworkIdExist(PV.netId)
        and NetworkGetEntityFromNetworkId(PV.netId) == veh
end

local function UpdateBlip()
    local want = PV.vehicle and IsHere(PV.vehicle) and NVA.Prefs.Get('pvBlip') == true and NVA.HasAccess('pv_blip')
    if not want then RemoveBlipIfAny() return end
    if PV.blip and DoesBlipExist(PV.blip) then return end
    PV.blip = AddBlipForEntity(PV.vehicle)
    SetBlipSprite(PV.blip, 225) -- car
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Personal Vehicle')
    EndTextCommandSetBlipName(PV.blip)
end

local function UpdateSubtitle()
    if menu then menu.MenuSubtitle = PV.vehicle and ('Yours: ' .. PV.name) or 'No personal vehicle set' end
end

local function Clear(message)
    RemoveBlipIfAny()
    PV.vehicle, PV.netId, PV.name = nil, nil, nil
    statusPending = false
    UpdateSubtitle()
    TriggerServerEvent('nva_menu:pv:clear')
    if message then NVA.Notify(message) end
end

-- Ask the server whether a vehicle we can't see any more was deleted or is just far away.
local function AskServer()
    if statusPending then return end
    statusPending = true
    TriggerServerEvent('nva_menu:pv:status')
end

RegisterNetEvent('nva_menu:pv:status', function(exists, distance)
    statusPending = false
    if not PV.vehicle or IsHere(PV.vehicle) then return end -- cleared meanwhile, or back in range
    if exists then
        Clear(('~r~Your personal vehicle is too far away~s~ (%d m). It is no longer your personal vehicle.')
            :format(math.floor(tonumber(distance) or 0)))
    else
        Clear('~r~Your personal vehicle was deleted.~s~ It is no longer your personal vehicle.')
    end
end)

-- The vehicle, if it can be used right now; otherwise nil (and it gets cleared if it's gone).
local function Usable()
    local veh = PV.vehicle
    if not veh then
        NVA.Notify('~r~You have no personal vehicle.~s~ Get in the driver seat and pick ~b~Set Vehicle~s~.')
        return nil
    end
    if not IsHere(veh) then
        AskServer()
        return nil
    end
    if IsEntityDead(veh) then
        Clear('~r~Your personal vehicle was destroyed.~s~ It is no longer your personal vehicle.')
        return nil
    end
    return veh
end

-- Like C# vMenu: actions on a networked vehicle need network control first.
local function WithControl(veh, action)
    if not NetworkHasControlOfEntity(veh) then
        local giveUp = GetGameTimer() + 1500
        repeat
            NetworkRequestControlOfEntity(veh)
            Wait(50)
        until NetworkHasControlOfEntity(veh) or GetGameTimer() > giveUp
    end
    if not NetworkHasControlOfEntity(veh) then
        NVA.Notify("~r~You can't control your personal vehicle right now.~s~ Is another player driving it?")
        return
    end
    action(veh)
end

local function SetCurrent()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then
        NVA.Notify('~r~Get in the driver seat~s~ of the vehicle you want as your personal vehicle.')
        return
    end
    RemoveBlipIfAny()
    local model = GetDisplayNameFromVehicleModel(GetEntityModel(veh))
    local label = GetLabelText(model)
    PV.vehicle = veh
    PV.netId = NetworkGetNetworkIdFromEntity(veh)
    PV.name = (label and label ~= '' and label ~= 'NULL') and label or model
    statusPending = false
    SetVehicleHasBeenOwnedByPlayer(veh, true)
    TriggerServerEvent('nva_menu:pv:set', PV.netId)
    UpdateBlip()
    UpdateSubtitle()
    NVA.Notify(('~g~%s~s~ is now your personal vehicle.'):format(PV.name))
end

-- Watch the vehicle: destroyed, deleted or out of range -> cleared with a message.
CreateThread(function()
    while true do
        Wait(2000)
        local veh = PV.vehicle
        if veh then
            if not IsHere(veh) then
                AskServer()
            elseif IsEntityDead(veh) then
                Clear('~r~Your personal vehicle was destroyed.~s~ It is no longer your personal vehicle.')
            else
                UpdateBlip()
            end
        end
    end
end)

local function Build()
    if menu then return menu end
    menu = Menu:New('Personal Vehicle', 'No personal vehicle set')
    MenuController:AddMenu(menu)

    setItem = MenuItem:New('Set Vehicle',
        'Make the vehicle you are driving your personal vehicle. Then you can control it from here, even when you are not in it.')
    menu:AddMenuItem(setItem)
    if NVA.HasAccess('pv_engine') then
        engineItem = MenuItem:New('Toggle Engine', 'Turn the engine on or off.')
        menu:AddMenuItem(engineItem)
    end
    if NVA.HasAccess('pv_lights') then
        local labels = {}
        for i, l in ipairs(LIGHT_MODES) do labels[i] = l.label end
        lightsItem = MenuListItem:New('Vehicle Lights', labels, 1, 'Pick a setting and press Enter.')
        menu:AddMenuItem(lightsItem)
    end
    if NVA.HasAccess('pv_lock_doors') then
        lockItem = MenuItem:New('Lock Doors', 'Lock the doors for everyone.')
        unlockItem = MenuItem:New('Unlock Doors', 'Unlock the doors.')
        menu:AddMenuItem(lockItem)
        menu:AddMenuItem(unlockItem)
    end
    if NVA.HasAccess('pv_horn') then
        hornItem = MenuItem:New('Sound Horn', 'Sound the horn for a second.')
        menu:AddMenuItem(hornItem)
    end
    if NVA.HasAccess('pv_kick_passengers') then
        kickItem = MenuItem:New('Kick Passengers', 'Make everyone else in your personal vehicle get out.')
        menu:AddMenuItem(kickItem)
    end
    if NVA.HasAccess('pv_blip') then
        blipItem = MenuCheckboxItem:New('Map Blip', 'Show your personal vehicle on the map. Saved on your PC.',
            NVA.Prefs.Get('pvBlip') == true)
        menu:AddMenuItem(blipItem)
    end

    menu.OnMenuOpen = function()
        if blipItem then blipItem.Checked = NVA.Prefs.Get('pvBlip') == true end
        UpdateSubtitle()
    end

    menu.OnItemSelect = function(_, item)
        if item == setItem then SetCurrent() return end
        if item ~= engineItem and item ~= lockItem and item ~= unlockItem and item ~= hornItem and item ~= kickItem then return end
        local veh = Usable()
        if not veh then return end
        if item == kickItem then
            TriggerServerEvent('nva_menu:pv:kick') -- other players' peds can only be moved by the server
            return
        end
        WithControl(veh, function(v)
            if item == engineItem then
                local on = not GetIsVehicleEngineRunning(v)
                SetVehicleEngineOn(v, on, false, true)
                NVA.Notify('Engine ' .. (on and '~g~on' or '~r~off') .. '~s~.')
            elseif item == lockItem then
                SetVehicleDoorsLocked(v, 2)
                SetVehicleDoorsLockedForAllPlayers(v, true)
                NVA.Notify('Doors ~r~locked~s~.')
            elseif item == unlockItem then
                SetVehicleDoorsLocked(v, 1)
                SetVehicleDoorsLockedForAllPlayers(v, false)
                NVA.Notify('Doors ~g~unlocked~s~.')
            elseif item == hornItem then
                StartVehicleHorn(v, 1000, GetHashKey('HELDDOWN'), false)
            end
        end)
    end

    menu.OnListItemSelect = function(_, item)
        if item ~= lightsItem then return end
        local choice = LIGHT_MODES[item.ListIndex] or LIGHT_MODES[3]
        local veh = Usable()
        if not veh then return end
        WithControl(veh, function(v)
            SetVehicleLights(v, choice.mode)
            NVA.Notify('Lights: ~b~' .. choice.label .. '~s~.')
        end)
    end

    menu.OnCheckboxChange = function(_, item, _, checked)
        if item == blipItem then
            NVA.Prefs.Set('pvBlip', checked)
            UpdateBlip()
        end
    end
    return menu
end

NVA.RegisterButton({
    id = 'personal_vehicle',
    label = 'Personal Vehicle',
    description = 'Control your own vehicle from anywhere: engine, lights, doors, horn, passengers, map blip.',
    order = 3.5,
    menu = Build,
})
