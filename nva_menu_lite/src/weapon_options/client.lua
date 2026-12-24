-- Weapon Options (client): the section's root button.
-- The menus themselves are vMenu-lua's WeaponOptions.lua and WeaponLoadouts.lua in this folder
-- (see their headers).

-- Weapon Loadouts sits inside Weapon Options, above the weapon categories.
WeaponOptionsMenu.AddExtraItems = function(menu)
    NVA.AddLink(menu, 'Weapon Loadouts',
        'Save your current weapons with their attachments, tints and ammo, and equip them again later. Saved on your PC.',
        NVA.HasAccess('weapon_loadouts'), WeaponLoadoutsMenu.GetMenu)
end

NVA.RegisterButton({
    id = 'weapon_options',
    label = 'Weapon Options',
    description = 'Spawn and customize weapons: categories, ammo, attachments, tints, parachutes and saved loadouts.',
    order = 2.5,
    menu = WeaponOptionsMenu.GetMenu,
})
