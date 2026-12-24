-- Player & Ped Options (client): the section menu.
-- The menus behind it come from vMenu-lua (PlayerOptions.lua, PlayerAppearance.lua,
-- MpPedCustomization.lua in this folder); this file links them and adds noclip
-- and Saved Outfits (written for nva_menu): save, wear, replace, rename, delete.

local hub = nil

local PLAYER_OPTION_FEATURES = {
    'godmode', 'invisible', 'unlimited_stamina', 'super_jump', 'fast_run', 'fast_swim',
    'heal_armor', 'clean_dry', 'no_ragdoll', 'player_extras',
}

-- ---------------------------------------------------------------------------
-- Saved Outfits (written for nva_menu)
-- The clothes and props of your current ped, saved on this PC in KVP
-- "outfit_<name>". Clothing numbers differ per ped model, so an outfit can
-- only be worn on the model it was saved on.
-- ---------------------------------------------------------------------------
local OUTFIT_PREFIX = 'outfit_'
local PROP_SLOTS = { 0, 1, 2, 6, 7 } -- hat, glasses, ears, watch, bracelet

local outfitsMenu, outfitMenu = nil, nil
local wearItem, replaceItem, renameItem, deleteItem = nil, nil, nil, nil
local currentOutfit = nil
local deleteArmed = false

local function ReadOutfit(ped)
    local data = { model = GetEntityModel(ped), components = {}, props = {} }
    for id = 0, 11 do
        data.components[#data.components + 1] = {
            id = id,
            d = GetPedDrawableVariation(ped, id),
            t = GetPedTextureVariation(ped, id),
            p = GetPedPaletteVariation(ped, id),
        }
    end
    for _, id in ipairs(PROP_SLOTS) do
        data.props[#data.props + 1] = {
            id = id,
            d = GetPedPropIndex(ped, id),
            t = GetPedPropTextureIndex(ped, id),
        }
    end
    return data
end

local function LoadOutfit(name)
    local raw = GetResourceKvpString(OUTFIT_PREFIX .. name)
    if not raw then return nil end
    local ok, data = pcall(json.decode, raw)
    if ok and type(data) == 'table' and type(data.components) == 'table' then return data end
    return nil
end

local function ListOutfits()
    local names = {}
    local handle = StartFindKvp(OUTFIT_PREFIX)
    if handle and handle ~= -1 then
        while true do
            local key = FindKvp(handle)
            if not key then break end
            names[#names + 1] = key:sub(#OUTFIT_PREFIX + 1)
        end
        EndFindKvp(handle)
    end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    return names
end

local function SaveOutfit(name, replace)
    local key = OUTFIT_PREFIX .. name
    if not replace and GetResourceKvpString(key) then
        NVA.Notify(('~r~An outfit called "%s" already exists.~s~ Use another name, or open it and pick Replace.'):format(name))
        return false
    end
    SetResourceKvp(key, json.encode(ReadOutfit(PlayerPedId())))
    NVA.Notify(('Outfit ~b~%s~s~ saved.'):format(name))
    return true
end

local function WearOutfit(name)
    local data = LoadOutfit(name)
    if not data then
        NVA.Notify('~r~That outfit could not be read.')
        return
    end
    local ped = PlayerPedId()
    if tonumber(data.model) ~= GetEntityModel(ped) then
        NVA.Notify('~r~This outfit was saved on a different ped model.~s~ Change to that ped first.')
        return
    end
    for _, c in ipairs(data.components) do
        SetPedComponentVariation(ped, tonumber(c.id) or 0, tonumber(c.d) or 0, tonumber(c.t) or 0, tonumber(c.p) or 0)
    end
    for _, pr in ipairs(type(data.props) == 'table' and data.props or {}) do
        local id, d = tonumber(pr.id) or 0, tonumber(pr.d) or -1
        if d < 0 then
            ClearPedProp(ped, id)
        else
            SetPedPropIndex(ped, id, d, tonumber(pr.t) or 0, true)
        end
    end
    NVA.Notify(('Outfit ~b~%s~s~ on.'):format(name))
end

local function RebuildOutfits()
    outfitsMenu:ClearMenuItems()
    local save = MenuItem:New('Save Current Outfit',
        'Save the clothes and props you are wearing now. An outfit only fits the ped model it was saved on.')
    save.ItemData = 'save'
    outfitsMenu:AddMenuItem(save)

    local names = ListOutfits()
    if #names == 0 then
        local none = MenuItem:New('No saved outfits yet', 'Use Save Current Outfit to add one.')
        none.Enabled = false
        outfitsMenu:AddMenuItem(none)
    end
    for _, name in ipairs(names) do
        local item = MenuItem:New(name, 'Wear, replace, rename or delete this outfit.')
        item.Label = '→→→'
        item.ItemData = { outfit = name }
        outfitsMenu:AddMenuItem(item)
        MenuController:BindMenuItem(outfitsMenu, outfitMenu, item)
    end
end

local function BuildOutfits()
    if outfitsMenu then return outfitsMenu end
    outfitsMenu = Menu:New('Saved Outfits', 'Saved on your PC')
    outfitMenu = Menu:New('Saved Outfit', '')
    MenuController:AddMenu(outfitsMenu)
    MenuController:AddMenu(outfitMenu)
    outfitMenu.ParentMenu = outfitsMenu

    wearItem = MenuItem:New('Wear Outfit', 'Put this outfit on.')
    replaceItem = MenuItem:New('Replace With Current Clothes', 'Save what you are wearing now over this outfit.')
    renameItem = MenuItem:New('Rename Outfit', 'Give this outfit a new name.')
    deleteItem = MenuItem:New('Delete Outfit', 'Delete this outfit. Press Enter twice.')
    outfitMenu:AddMenuItem(wearItem)
    outfitMenu:AddMenuItem(replaceItem)
    outfitMenu:AddMenuItem(renameItem)
    outfitMenu:AddMenuItem(deleteItem)

    outfitsMenu.OnMenuOpen = function() RebuildOutfits() end
    outfitsMenu.OnItemSelect = function(_, item)
        if item.ItemData == 'save' then
            CreateThread(function()
                local text = NVA_GetUserInput({ title = 'Outfit Name', maxLength = 30 })
                local name = text and text:gsub('^%s+', ''):gsub('%s+$', '')
                if not name or name == '' then return end
                if SaveOutfit(name, false) and outfitsMenu:IsVisible() then RebuildOutfits() end
            end)
        elseif type(item.ItemData) == 'table' then
            currentOutfit = item.ItemData.outfit -- the outfit menu opens right after this
            outfitMenu.MenuSubtitle = currentOutfit
        end
    end

    outfitMenu.OnMenuOpen = function()
        deleteArmed = false
        deleteItem.Text = 'Delete Outfit'
    end
    outfitMenu.OnItemSelect = function(_, item)
        if not currentOutfit then return end
        if item == wearItem then
            WearOutfit(currentOutfit)
        elseif item == replaceItem then
            SaveOutfit(currentOutfit, true)
        elseif item == renameItem then
            local oldName = currentOutfit
            CreateThread(function()
                local text = NVA_GetUserInput({ title = 'New Outfit Name', default = oldName, maxLength = 30 })
                local name = text and text:gsub('^%s+', ''):gsub('%s+$', '')
                if not name or name == '' or name == oldName then return end
                if GetResourceKvpString(OUTFIT_PREFIX .. name) then
                    NVA.Notify(('~r~An outfit called "%s" already exists.'):format(name))
                    return
                end
                SetResourceKvp(OUTFIT_PREFIX .. name, GetResourceKvpString(OUTFIT_PREFIX .. oldName) or '')
                DeleteResourceKvp(OUTFIT_PREFIX .. oldName)
                currentOutfit = name
                outfitMenu.MenuSubtitle = name
                NVA.Notify(('Outfit renamed to ~b~%s~s~.'):format(name))
            end)
        elseif item == deleteItem then
            if not deleteArmed then
                deleteArmed = true
                deleteItem.Text = 'Delete Outfit (press again)'
                return
            end
            DeleteResourceKvp(OUTFIT_PREFIX .. currentOutfit)
            NVA.Notify(('Outfit ~b~%s~s~ deleted.'):format(currentOutfit))
            currentOutfit = nil
            outfitMenu:GoBack()
        end
    end
    return outfitsMenu
end

local function BuildHub()
    if hub then return hub end
    hub = Menu:New('Player & Ped', 'Player & Ped Options')
    MenuController:AddMenu(hub)

    NVA.AddLink(hub, 'Player Options',
        'God mode, invisible, stamina, super jump, fast run and swim, no ragdoll, heal and armour, clean and dry.',
        NVA.AnyAccess(PLAYER_OPTION_FEATURES), PlayerOptionsMenu.GetMenu)

    NVA.AddLink(hub, 'Ped & Clothing',
        'Change your ped, change its clothes and props, and manage your saved peds.',
        NVA.AnyAccess({ 'ped_selector', 'ped_clothing', 'saved_peds' }), PlayerAppearanceMenu.GetMenu)

    NVA.AddLink(hub, 'Saved Outfits',
        'Save the clothes and props you are wearing and put them back on later. Saved on your PC.',
        NVA.HasAccess('saved_outfits'), BuildOutfits)

    NVA.AddLink(hub, 'MP Character',
        'Create and edit MP characters: parents, face, hair, makeup, tattoos and clothes. Saved characters work as outfits.',
        NVA.AnyAccess({ 'mp_character', 'saved_peds' }), MpPedCustomizationMenu.GetMenu)

    if NVA.HasAccess('noclip') then
        local noclip = MenuCheckboxItem:New('Noclip',
            ('Fly through everything. Key: %s (change it in GTA Settings > Key Bindings > FiveM). You stay where you stop.')
                :format(Config.Noclip.key),
            Noclip.IsNoclipActive())
        hub:AddMenuItem(noclip)

        hub.OnMenuOpen = function()
            noclip.Checked = Noclip.IsNoclipActive()
        end
        hub.OnCheckboxChange = function(_, item, _, checked)
            if item == noclip and checked ~= Noclip.IsNoclipActive() then
                Noclip.Toggle()
            end
        end
    end

    return hub
end

NVA.RegisterButton({
    id = 'player_options',
    label = 'Player & Ped Options',
    description = 'Player options, ped and clothing, MP character creator, saved peds and outfits, noclip.',
    order = 2,
    menu = BuildHub,
})
