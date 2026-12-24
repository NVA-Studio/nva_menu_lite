-- Vehicle Options (client): the section menu.
-- The menus behind it come from vMenu-lua (VehicleSpawner.lua, SavedVehicles.lua,
-- VehicleOptions.lua in this folder); this file only links them.

local hub = nil

local VEHICLE_OPTION_FEATURES = {
    'vehicle_repair', 'vehicle_wash', 'vehicle_flip', 'vehicle_delete', 'vehicle_mods',
    'vehicle_controls', 'vehicle_extras',
}

local function BuildHub()
    if hub then return hub end
    hub = Menu:New('Vehicles', 'Vehicle Options')
    MenuController:AddMenu(hub)

    NVA.AddLink(hub, 'Vehicle Spawner',
        'Spawn a vehicle by class, or by its model name.',
        NVA.HasAccess('vehicle_spawner'), VehicleSpawnerMenu.GetMenu)

    NVA.AddLink(hub, 'Saved Vehicles',
        'Save your current vehicle with all its mods and spawn it again later. Saved on your PC, so you keep them on every server with this menu.',
        NVA.HasAccess('saved_vehicles'), SavedVehiclesMenu.GetMenu)

    NVA.AddLink(hub, 'Vehicle Options',
        'Repair, wash, flip, delete, and change mods, colours, neon, liveries, doors, windows and engine.',
        NVA.AnyAccess(VEHICLE_OPTION_FEATURES), VehicleOptionsMenu.GetMenu)

    return hub
end

NVA.RegisterButton({
    id = 'vehicle_options',
    label = 'Vehicle Options',
    description = 'Spawn, save, repair and tune vehicles.',
    order = 3,
    menu = BuildHub,
})
