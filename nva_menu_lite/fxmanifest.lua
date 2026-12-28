-- nva_menu_lite is open source under GPL-3.0. It is based on vMenu (Tom Grobbe) and vMenu-lua (normal88): see CREDITS.md.

fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'nva_menu_lite'
author 'NVA Studio'
description 'vMenu-style player menu drawn by nva_lib.'
version '3.8.0'
nva_locales 'yes'

dependency 'nva_lib'

shared_scripts {
    'config.lua',
    'src/shared/perms.lua',
    'src/shared/vmenu_perms.lua',
    'src/weapon_options/categories.lua',
}

client_scripts {
    -- menu engine: vMenu-style API, drawn by nva_lib
    'src/common/enums/Icon.lua',
    'src/core/ui/menu.lua',
    'src/core/ui/input.lua',
    'src/core/root.lua',

    -- helpers and data from vMenu-lua
    'src/common/modules/Locale.lua',
    'src/common/modules/Notification.lua',
    'src/common/modules/ConfigManager.lua',
    'src/common/modules/CommonFunctions.lua',
    'src/common/modules/Noclip.lua',
    'src/common/modules/FaceSyncFix.lua',
    'src/common/modules/CameraManager.lua',
    'src/common/modules/PedPreview.lua',
    'src/common/data/ValidWeapon.lua',
    'src/common/data/VehicleData.lua',
    'src/common/data/VehicleColors.lua',
    'src/common/data/PedModels.lua',
    'src/common/data/PedScenarios.lua',
    'src/common/data/TattoosData.lua',

    -- one block per root button (each folder's client.lua registers the button)
    'src/online_players/client.lua',

    'src/player_options/PlayerOptions.lua',
    'src/player_options/PlayerAppearance.lua',
    'src/player_options/MpPedCustomization.lua',
    'src/player_options/client.lua',

    'src/weapon_options/WeaponOptions.lua',
    'src/weapon_options/WeaponLoadouts.lua',
    'src/weapon_options/client.lua',

    'src/vehicle_options/VehicleSpawner.lua',
    'src/vehicle_options/SavedVehicles.lua',
    'src/vehicle_options/VehicleOptions.lua',
    'src/vehicle_options/VehicleOptionsMore.lua',
    'src/vehicle_options/client.lua',
    'src/personal_vehicle/client.lua',

    'src/world_weather/TimeOptions.lua',
    'src/world_weather/WeatherOptions.lua',
    'src/world_weather/client.lua',

    'src/misc_options/client.lua',
    'src/misc_settings/client.lua',
}

server_scripts {
    'src/core/access.lua',
    'src/online_players/server.lua',
    'src/personal_vehicle/server.lua',
    'src/world_weather/server.lua',
    'src/misc_options/server.lua',
    'src/weapon_options/server.lua',
}

-- translations (language: setr nva_locale in server.cfg)
files {
    'locales/*.json',
}

escrow_ignore {
    'locales/*.json',
}
