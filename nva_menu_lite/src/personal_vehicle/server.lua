-- Personal Vehicle (server): remembers each player's personal vehicle, kicks other players out
-- of it for its owner, and tells the owner whether a vehicle they can't see was deleted or is
-- just out of range (the server sees every entity with OneSync).
-- Written for nva_menu; kicking works like C# vMenu's vMenu:GetOutOfCar (TaskLeaveVehicle on the
-- server, flag 16 = warp out). See CREDITS.md.

local personal = {} -- [source] = network id of their personal vehicle

local function VehicleOf(src)
    local netId = personal[src]
    if not netId then return nil end
    local veh = NetworkGetEntityFromNetworkId(netId)
    if veh == 0 or not DoesEntityExist(veh) then return nil end
    return veh
end

RegisterNetEvent('nva_menu:pv:set', function(netId)
    local src = source
    if not NVA.HasAccess(src, 'personal_vehicle') then return end
    netId = tonumber(netId)
    if not netId then return end
    local veh = NetworkGetEntityFromNetworkId(netId)
    if veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return end
    if GetVehiclePedIsIn(GetPlayerPed(src), false) ~= veh then return end -- you must be in it right now
    personal[src] = netId
end)

RegisterNetEvent('nva_menu:pv:clear', function()
    personal[source] = nil
end)

RegisterNetEvent('nva_menu:pv:status', function()
    local src = source
    local veh = VehicleOf(src)
    local distance = nil
    if veh then
        distance = #(GetEntityCoords(veh) - GetEntityCoords(GetPlayerPed(src)))
    end
    TriggerClientEvent('nva_menu:pv:status', src, veh ~= nil, distance)
end)

RegisterNetEvent('nva_menu:pv:kick', function()
    local src = source
    if not NVA.HasAccess(src, 'personal_vehicle') or not NVA.HasAccess(src, 'pv_kick_passengers') then return end
    local veh = VehicleOf(src)
    if not veh then return end
    local myPed = GetPlayerPed(src)
    local kicked = 0
    for seat = -1, 14 do
        local ped = GetPedInVehicleSeat(veh, seat)
        if ped ~= 0 and ped ~= myPed then
            TaskLeaveVehicle(ped, veh, 16)
            kicked = kicked + 1
            if IsPedAPlayer(ped) then
                TriggerClientEvent('nva_menu:notify', NetworkGetEntityOwner(ped), 'The owner of this vehicle kicked you out.')
            end
        end
    end
    TriggerClientEvent('nva_menu:notify', src, kicked > 0 and ('Kicked %d passenger(s) out.'):format(kicked)
        or 'Nobody else is in your personal vehicle.')
end)

AddEventHandler('playerDropped', function()
    personal[source] = nil
end)
