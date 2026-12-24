-- From vMenu-lua (client/menus/VehicleSpawner.lua) by normal88, a Lua rewrite of vMenu by Tom Grobbe.
-- https://github.com/normal88/vMenu-lua  /  https://github.com/TomGrobbe/vMenu
-- Modified for nva_menu: all 23 GTA vehicle classes built from the game's own
-- model list (addons included), classes sorted, optional per-class permissions
-- (vehicle_class_<name>), "spawn inside" / "replace previous" saved in Client
-- Preferences, no webhook log event. See CREDITS.md.

VehicleSpawnerMenu = {}

local menu = nil

VehicleSpawnerMenu.SpawnInVehicle = true
VehicleSpawnerMenu.ReplaceVehicle = true
VehicleSpawnerMenu.LastSpawnedVehicle = nil

-- GTA vehicle classes, in the game's order (GetVehicleClassFromName returns the index)
local CLASSES = {
    [0] = 'Compacts', 'Sedans', 'SUVs', 'Coupes', 'Muscle', 'Sports Classics', 'Sports', 'Super',
    'Motorcycles', 'Off-road', 'Industrial', 'Utility', 'Vans', 'Cycles', 'Boats', 'Helicopters',
    'Planes', 'Service', 'Emergency', 'Military', 'Commercial', 'Trains', 'Open Wheel',
}
local SKIP_CLASSES = { [21] = true } -- trains can't be spawned like normal vehicles

-- 'Sports Classics' -> 'vehicle_class_sports_classics'
local function ClassFeature(className)
    return 'vehicle_class_' .. className:lower():gsub('[^%w]+', '_')
end

local function ClassAllowed(className)
    return NVA.HasAccess(ClassFeature(className))
end

local function DisplayName(model)
    local label = GetDisplayNameFromVehicleModel(GetHashKey(model))
    local text = label and GetLabelText(label)
    if not text or text == '' or text == 'NULL' then text = model end
    return text
end

-- { [classIndex] = { { model = 'adder', name = 'Adder' }, ... } }
local function CollectVehicles()
    local byClass = {}
    local models = GetAllVehicleModels and GetAllVehicleModels() or nil

    if type(models) == 'table' and #models > 0 then
        for _, model in ipairs(models) do
            local hash = GetHashKey(model)
            if IsModelInCdimage(hash) and IsModelAVehicle(hash) then
                local class = GetVehicleClassFromName(hash)
                if CLASSES[class] and not SKIP_CLASSES[class] then
                    byClass[class] = byClass[class] or {}
                    table.insert(byClass[class], { model = model, name = DisplayName(model) })
                end
            end
        end
    elseif VehicleData and VehicleData.VehicleClasses then
        -- fallback: vMenu-lua's built-in list
        local index = {}
        for i, name in pairs(CLASSES) do index[name] = i end
        for className, list in pairs(VehicleData.VehicleClasses) do
            local class = index[className]
            if class then
                byClass[class] = byClass[class] or {}
                for _, model in ipairs(list) do
                    table.insert(byClass[class], { model = model, name = DisplayName(model) })
                end
            end
        end
    end

    for _, list in pairs(byClass) do
        table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    end
    return byClass
end

local function SpawnVehicle(modelName, spawnInside, replacePrevious)
    local model = GetHashKey(modelName)

    if not IsModelInCdimage(model) or not IsModelAVehicle(model) then
        Notify.Error("Invalid vehicle model: ~r~" .. modelName)
        return false
    end

    local className = CLASSES[GetVehicleClassFromName(model)]
    if className and not ClassAllowed(className) then
        Notify.Error("You are not allowed to spawn ~r~" .. className .. "~s~ vehicles.")
        return false
    end

    RequestModel(model)
    local timeout = 0
    while not HasModelLoaded(model) do
        Wait(10)
        timeout = timeout + 10
        if timeout > 5000 then
            Notify.Error("Failed to load vehicle model.")
            return false
        end
    end

    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    local forwardX = pos.x + (math.sin(math.rad(-heading)) * 5.0)
    local forwardY = pos.y + (math.cos(math.rad(-heading)) * 5.0)

    if replacePrevious and VehicleSpawnerMenu.LastSpawnedVehicle ~= nil then
        if DoesEntityExist(VehicleSpawnerMenu.LastSpawnedVehicle) then
            SetEntityAsMissionEntity(VehicleSpawnerMenu.LastSpawnedVehicle, true, true)
            DeleteVehicle(VehicleSpawnerMenu.LastSpawnedVehicle)
        end
        VehicleSpawnerMenu.LastSpawnedVehicle = nil
    end

    local vehicle = CreateVehicle(model, forwardX, forwardY, pos.z, heading, true, false)
    SetVehicleOnGroundProperly(vehicle)
    SetVehicleHasBeenOwnedByPlayer(vehicle, true)
    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehRadioStation(vehicle, "OFF")
    SetModelAsNoLongerNeeded(model)

    VehicleSpawnerMenu.LastSpawnedVehicle = vehicle

    if spawnInside then
        TaskWarpPedIntoVehicle(ped, vehicle, -1)
    end
    return true
end

VehicleSpawnerMenu.SpawnVehicle = SpawnVehicle

function VehicleSpawnerMenu.CreateMenu()
    menu = Menu:New("Vehicle Spawner", "Spawn Vehicles")
    MenuController:AddMenu(menu)

    if NVA.Prefs then
        VehicleSpawnerMenu.SpawnInVehicle = NVA.Prefs.Get('spawnInside')
        VehicleSpawnerMenu.ReplaceVehicle = NVA.Prefs.Get('replacePrevious')
    end

    local spawnByNameBtn = MenuItem:New("Spawn Vehicle By Name", "Enter the model name of a vehicle to spawn (for example: adder).")
    local spawnInsideCheckbox = MenuCheckboxItem:New("Spawn Inside Vehicle",
        "Put yourself in the driver seat when a vehicle spawns. Saved in Client Preferences.", VehicleSpawnerMenu.SpawnInVehicle)
    local replacePrevCheckbox = MenuCheckboxItem:New("Replace Previous Vehicle",
        "Delete the vehicle you spawned before. Saved in Client Preferences.", VehicleSpawnerMenu.ReplaceVehicle)

    if PermissionsManager.IsAllowed(PermissionsManager.Permission.VSSpawnByName) then
        menu:AddMenuItem(spawnByNameBtn)
    end
    menu:AddMenuItem(spawnInsideCheckbox)
    menu:AddMenuItem(replacePrevCheckbox)

    local byClass = CollectVehicles()
    for class = 0, 22 do
        local className = CLASSES[class]
        local vehicles = byClass[class]
        if vehicles and #vehicles > 0 and ClassAllowed(className) then
            local categoryMenu = Menu:New("Vehicle Spawner", className)
            MenuController:AddMenu(categoryMenu)

            local categoryBtn = MenuItem:New(className, "Spawn a vehicle from the " .. className .. " class.")
            categoryBtn.Label = "→→→"
            menu:AddMenuItem(categoryBtn)
            MenuController:BindMenuItem(menu, categoryMenu, categoryBtn)

            for _, v in ipairs(vehicles) do
                local vehicleBtn = MenuItem:New(v.name, "Spawn " .. v.name .. " (" .. v.model .. ").")
                vehicleBtn.ItemData = v.model
                categoryMenu:AddMenuItem(vehicleBtn)
            end

            PedPreview.Register(categoryMenu, function(sender)
                local item = sender:GetMenuItems()[sender.CurrentIndex]
                local vehicleName = item and item.ItemData
                if type(vehicleName) ~= "string" then return nil end
                return vehicleName, vehicleName, nil, nil, "vehicle"
            end)

            categoryMenu.OnItemSelect = function(sender, item, index)
                local vehicleName = item.ItemData
                if vehicleName then
                    SpawnVehicle(vehicleName, VehicleSpawnerMenu.SpawnInVehicle, VehicleSpawnerMenu.ReplaceVehicle)
                end
            end
        end
    end

    menu.OnMenuOpen = function()
        spawnInsideCheckbox.Checked = VehicleSpawnerMenu.SpawnInVehicle
        replacePrevCheckbox.Checked = VehicleSpawnerMenu.ReplaceVehicle
    end

    menu.OnCheckboxChange = function(sender, item, index, checked)
        if item == spawnInsideCheckbox then
            VehicleSpawnerMenu.SpawnInVehicle = checked
            if NVA.Prefs then NVA.Prefs.Set('spawnInside', checked) end
            Notify.Custom("Spawn inside vehicle is now " .. (checked and "~g~enabled~s~" or "~r~disabled~s~") .. ".")
        elseif item == replacePrevCheckbox then
            VehicleSpawnerMenu.ReplaceVehicle = checked
            if NVA.Prefs then NVA.Prefs.Set('replacePrevious', checked) end
            Notify.Custom("Replace previous vehicle is now " .. (checked and "~g~enabled~s~" or "~r~disabled~s~") .. ".")
        end
    end

    menu.OnItemSelect = function(sender, item, index)
        if item == spawnByNameBtn then
            DisplayOnscreenKeyboard(1, "FMMC_KEY_TIP8", "", "", "", "", "", 60)
            while UpdateOnscreenKeyboard() == 0 do
                Wait(0)
            end
            local vehicleName = GetOnscreenKeyboardResult()
            if vehicleName and vehicleName ~= "" then
                SpawnVehicle(vehicleName, VehicleSpawnerMenu.SpawnInVehicle, VehicleSpawnerMenu.ReplaceVehicle)
            end
        end
    end

    return menu
end

function VehicleSpawnerMenu.GetMenu()
    if menu == nil then
        VehicleSpawnerMenu.CreateMenu()
    end
    return menu
end

return VehicleSpawnerMenu
