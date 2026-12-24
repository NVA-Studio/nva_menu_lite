-- Weapons from the menu as nva_inventory items (Config.Inventory.UseNvaInventory).
-- The client only asks; every weapon is checked against the same permissions as the menu.

local categoryOf = {}
for _, cat in ipairs(NvaWeaponCategories) do
    for _, w in ipairs(cat.weapons) do categoryOf[w.name:upper()] = cat.feature end
end

local lastAsk = {}

RegisterNetEvent('nva_menu:weaponItems', function(names, all)
    local src = source
    if not (Config.Inventory and Config.Inventory.UseNvaInventory) then return end
    if GetResourceState('nva_inventory') ~= 'started' then return end
    if type(names) ~= 'table' or #names > 200 then return end
    local now = GetGameTimer()
    if lastAsk[src] and now - lastAsk[src] < 500 then return end
    lastAsk[src] = now

    if not NVA.HasAccess(src, 'weapon_options') then return end
    if all and not NVA.HasAccess(src, 'weapon_get_all') then return end

    local ammo = Config.Inventory.WeaponAmmo or 250
    local given, full = 0, false
    for _, name in ipairs(names) do
        name = tostring(name):upper()
        local feature = categoryOf[name]
        local ok = feature and NVA.HasAccess(src, feature) or (not feature and NVA.HasAccess(src, 'weapon_spawn_by_name'))
        if ok then
            local added = exports.nva_inventory:AddItem(src, name, 1, { ammo = ammo })
            if added then given = given + 1 else full = true break end
        end
    end
    local msg = given > 0 and (given == 1 and 'Weapon added to your inventory.' or ('%d weapons added to your inventory.'):format(given)) or nil
    if full then msg = (msg and msg .. ' ' or '') .. 'No room for more.' end
    if msg then TriggerClientEvent('nva_inventory:notify', src, msg, full and 'error' or 'success') end
end)

AddEventHandler('playerDropped', function() lastAsk[source] = nil end)
