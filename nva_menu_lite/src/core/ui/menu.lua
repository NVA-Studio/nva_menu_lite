-- nva_menu menu API (client)
--
-- Same API as vMenu-lua's Menu.lua / MenuController.lua / items/*.lua
-- (Menu:New, AddMenuItem, MenuController:BindMenuItem, item fields like
-- .Checked / .ListIndex / .Label, events like OnItemSelect), so the vMenu
-- feature files work unchanged. The difference: nothing is drawn with GTA
-- natives here; every menu is sent to nva_lib (exports.nva_lib:OpenMenu).
--
-- Based on the API of vMenu-lua by normal88 (https://github.com/normal88/vMenu-lua),
-- itself a Lua rewrite of vMenu by Tom Grobbe (https://github.com/TomGrobbe/vMenu).
-- See CREDITS.md.

local ARROWS = { ['→→→'] = true, ['→'] = true, ['>>>'] = true }

-- vMenu Icon ids -> nva_lib icons. Left empty on purpose: nva_menu draws no icons.
local ICON_NAMES = {}

local nextUid = 0
local function NewUid()
    nextUid = nextUid + 1
    return nextUid
end

-- ===========================================================================
-- Items
-- ===========================================================================
MenuItem = {}
MenuItem.__index = MenuItem
MenuItem.WIDTH = 500.0
MenuItem.ROW_HEIGHT = 38.0

function MenuItem:New(text, description)
    local self = setmetatable({}, MenuItem)
    self.Text = text or 'N/A'
    self.Label = nil
    self.Description = description
    self.LeftIcon = Icon.NONE
    self.RightIcon = Icon.NONE
    self.Enabled = true
    self.ItemData = nil
    self.ParentMenu = nil
    self.PositionOnScreen = 0
    self._uid = NewUid()
    self._kind = 'button'
    return self
end

function MenuItem:GetIndex()
    if self.ParentMenu then
        for i, item in ipairs(self.ParentMenu:GetMenuItems()) do
            if item == self then return i end
        end
    end
    return -1
end

function MenuItem:IsSelected()
    return self.ParentMenu ~= nil and self.ParentMenu.CurrentIndex == self:GetIndex()
end

function MenuItem:Select()
    self.ParentMenu:ItemSelectedEvent(self, self:GetIndex())
end

function MenuItem:GoRight()
    if self.Enabled then self.ParentMenu:SelectItem(self) end
end

function MenuItem:GoLeft() end
function MenuItem:Draw() end

-- Checkbox ------------------------------------------------------------------
MenuCheckboxItem = setmetatable({}, { __index = MenuItem })
MenuCheckboxItem.__index = MenuCheckboxItem
MenuCheckboxItem.CheckboxStyle = { Cross = 0, Tick = 1 }

function MenuCheckboxItem:New(text, description, checked)
    local self = setmetatable(MenuItem:New(text, description), MenuCheckboxItem)
    self.Checked = checked or false
    self.Style = MenuCheckboxItem.CheckboxStyle.Tick
    self._kind = 'checkbox'
    return self
end

function MenuCheckboxItem:Select()
    self.Checked = not self.Checked
    self.ParentMenu:CheckboxChangedEvent(self, self:GetIndex(), self.Checked)
end

-- List ----------------------------------------------------------------------
MenuListItem = setmetatable({}, { __index = MenuItem })
MenuListItem.__index = MenuListItem
MenuListItem.ColorPanelType = { Hair = 0, Makeup = 1 }

function MenuListItem:New(text, items, index, description)
    local self = setmetatable(MenuItem:New(text, description), MenuListItem)
    self.ListItems = items or {}
    self.ListIndex = index or 1
    self.HideArrowsWhenNotSelected = false
    self.ShowOpacityPanel = false
    self.ShowColorPanel = false
    self.ColorPanelColorType = MenuListItem.ColorPanelType.Hair
    self._kind = 'list'
    return self
end

function MenuListItem:ItemsCount()
    return #self.ListItems
end

function MenuListItem:GetCurrentSelection()
    if self:ItemsCount() > 0 and self.ListIndex >= 1 and self.ListIndex <= self:ItemsCount() then
        return self.ListItems[self.ListIndex]
    end
    return nil
end

function MenuListItem:Select()
    self.ParentMenu:ListItemSelectEvent(self.ParentMenu, self, self.ListIndex, self:GetIndex())
end

-- Slider --------------------------------------------------------------------
MenuSliderItem = setmetatable({}, { __index = MenuItem })
MenuSliderItem.__index = MenuSliderItem

function MenuSliderItem:New(text, description, min, max, startPosition, showDivider)
    local self = setmetatable(MenuItem:New(text, description), MenuSliderItem)
    self.Min = min or 0
    self.Max = max or 10
    self.Position = startPosition or 0
    self.ShowDivider = showDivider or false
    self.SliderLeftIcon = Icon.NONE
    self.SliderRightIcon = Icon.NONE
    self.BackgroundColor = { 24, 93, 151, 255 }
    self.BarColor = { 53, 165, 223, 255 }
    self._kind = 'slider'
    return self
end

function MenuSliderItem:Select()
    self.ParentMenu:SliderSelectedEvent(self.ParentMenu, self, self.Position, self:GetIndex())
end

-- Dynamic list --------------------------------------------------------------
MenuDynamicListItem = setmetatable({}, { __index = MenuItem })
MenuDynamicListItem.__index = MenuDynamicListItem

function MenuDynamicListItem:New(text, initialValue, callback, description)
    local self = setmetatable(MenuItem:New(text, description), MenuDynamicListItem)
    self.CurrentItem = initialValue or 'N/A'
    self.Callback = callback
    self.HideArrowsWhenNotSelected = false
    self._kind = 'dynamic'
    return self
end

function MenuDynamicListItem:Select()
    self.ParentMenu:DynamicListItemSelectEvent(self.ParentMenu, self, self.CurrentItem)
end

-- ===========================================================================
-- Menu
-- ===========================================================================
Menu = {}
Menu.__index = Menu
Menu.WIDTH = 500.0 -- only kept so old code that reads it doesn't break
Menu.HEADER_HEIGHT = 110.0

function Menu:New(title, subtitle)
    local self = setmetatable({}, Menu)
    self.MenuTitle = title or 'Menu'
    self.MenuSubtitle = subtitle or ''
    self.HeaderTexture = { dict = nil, name = nil }
    self.ParentMenu = nil
    self.IgnoreDontOpenMenus = false
    self.MaxItemsOnScreen = 10
    self.EnableInstructionalButtons = true
    self.CounterPreText = nil
    self.Position = { x = 0.0, y = 0.0 }
    self.MenuItemsYOffset = 0.0
    self.ShowWeaponStatsPanel = false
    self.ShowVehicleStatsPanel = false
    self.LeftAligned = false
    self.CurrentIndex = 1

    self._menuItems = {}
    self._filterItems = {}
    self._filterActive = false
    self._currentIndex = 1
    self._viewIndexOffset = 0
    self._visible = false
    self._resetSelection = false

    self.OnItemSelect = nil
    self.OnCheckboxChange = nil
    self.OnListItemSelect = nil
    self.OnListIndexChange = nil
    self.OnMenuClose = nil
    self.OnMenuOpen = nil
    self.OnIndexChange = nil
    self.OnSliderPositionChange = nil
    self.OnSliderItemSelect = nil
    self.OnDynamicListItemCurrentItemChange = nil
    self.OnDynamicListItemSelect = nil
    return self
end

function Menu:Size()
    return #self:GetMenuItems()
end

function Menu:GetMenuItems()
    return self._filterActive and self._filterItems or self._menuItems
end

function Menu:AddMenuItem(item)
    item.ParentMenu = self
    table.insert(self._menuItems, item)
end

function Menu:RemoveMenuItem(item)
    for i, menuItem in ipairs(self._menuItems) do
        if menuItem == item then
            table.remove(self._menuItems, i)
            break
        end
    end
end

function Menu:RemoveMenuItemAt(index)
    table.remove(self._menuItems, index)
end

function Menu:ClearMenuItems()
    self._menuItems = {}
    self._filterItems = {}
    self._currentIndex = 1
    self._viewIndexOffset = 0
    self.CurrentIndex = 1
    self._resetSelection = true -- like vMenu: a rebuilt list starts at the top
end

function Menu:GetCurrentIndex()
    return self._currentIndex
end

function Menu:SetCurrentIndex(index)
    local size = math.max(1, self:Size())
    local newIndex = math.max(1, math.min(size, math.floor(tonumber(index) or 1)))
    local oldIndex = self._currentIndex
    if oldIndex ~= newIndex then
        local items = self:GetMenuItems()
        self._currentIndex = newIndex
        self.CurrentIndex = newIndex
        self:IndexChangeEvent(self, items[oldIndex], items[newIndex], oldIndex, newIndex)
    end
end

function Menu:RefreshIndex(index)
    self._currentIndex = index or 1
    self.CurrentIndex = self._currentIndex
    self._resetSelection = true
end

function Menu:UpdateViewIndexOffset() end
function Menu:Draw() end

function Menu:OpenMenu()
    MenuController:_Show(self)
end

function Menu:CloseMenu()
    MenuController:_Hide(self)
end

function Menu:IsVisible()
    return self._visible
end

function Menu:GoBack()
    self:CloseMenu()
    if self.ParentMenu then
        self.ParentMenu:OpenMenu()
    end
end

function Menu:GoUp()
    local size = self:Size()
    if size > 0 then self:SetCurrentIndex(self._currentIndex <= 1 and size or self._currentIndex - 1) end
end

function Menu:GoDown()
    local size = self:Size()
    if size > 0 then self:SetCurrentIndex(self._currentIndex >= size and 1 or self._currentIndex + 1) end
end

function Menu:GoLeft()
    local item = self:GetMenuItems()[self._currentIndex]
    if item then item:GoLeft() end
end

function Menu:GoRight()
    local item = self:GetMenuItems()[self._currentIndex]
    if item then item:GoRight() end
end

function Menu:SelectItem(index)
    local item
    if type(index) == 'number' then
        self:SetCurrentIndex(index)
        item = self:GetMenuItems()[self._currentIndex]
    elseif type(index) == 'table' then
        item = index
    else
        item = self:GetMenuItems()[self._currentIndex]
    end
    if not item or not item.Enabled then return end

    item:Select()
    local submenu = MenuController.MenuButtons[item]
    if submenu and self._visible then
        self:CloseMenu()
        submenu:OpenMenu()
    end
end

-- Events (same signatures as vMenu) ------------------------------------------
function Menu:ItemSelectedEvent(menuItem, itemIndex)
    if self.OnItemSelect then self.OnItemSelect(self, menuItem, itemIndex) end
end

function Menu:CheckboxChangedEvent(menuItem, itemIndex, checked)
    if self.OnCheckboxChange then self.OnCheckboxChange(self, menuItem, itemIndex, checked) end
end

function Menu:ListItemSelectEvent(menu, listItem, selectedIndex, itemIndex)
    if self.OnListItemSelect then self.OnListItemSelect(menu, listItem, selectedIndex, itemIndex) end
end

function Menu:ListItemIndexChangeEvent(menu, listItem, oldIndex, newIndex, itemIndex)
    if self.OnListIndexChange then self.OnListIndexChange(menu, listItem, oldIndex, newIndex, itemIndex) end
end

function Menu:MenuCloseEvent(menu)
    if self.OnMenuClose then self.OnMenuClose(menu) end
end

function Menu:MenuOpenEvent(menu)
    if self.OnMenuOpen then self.OnMenuOpen(menu) end
end

function Menu:IndexChangeEvent(menu, oldItem, newItem, oldIndex, newIndex)
    if self.OnIndexChange then self.OnIndexChange(menu, oldItem, newItem, oldIndex, newIndex) end
end

function Menu:SliderItemChangedEvent(menu, sliderItem, oldPosition, newPosition, itemIndex)
    if self.OnSliderPositionChange then self.OnSliderPositionChange(menu, sliderItem, oldPosition, newPosition, itemIndex) end
end

function Menu:SliderSelectedEvent(menu, sliderItem, position, itemIndex)
    if self.OnSliderItemSelect then self.OnSliderItemSelect(menu, sliderItem, position, itemIndex) end
end

function Menu:DynamicListItemCurrentItemChanged(menu, dynamicListItem, oldValue, newValue)
    if self.OnDynamicListItemCurrentItemChange then
        self.OnDynamicListItemCurrentItemChange(menu, dynamicListItem, oldValue, newValue)
    end
end

function Menu:DynamicListItemSelectEvent(menu, dynamicListItem, currentItem)
    if self.OnDynamicListItemSelect then self.OnDynamicListItemSelect(menu, dynamicListItem, currentItem) end
end

-- ===========================================================================
-- MenuController
-- ===========================================================================
MenuController = {
    Menus = {},
    VisibleMenus = {},
    MenuButtons = setmetatable({}, { __mode = 'k' }), -- item -> submenu it opens
    MainMenu = nil,
    DisableMenuButtons = false,
    NavigateMenuUsingArrows = true,
    EnableManualGCs = false,
    DontOpenAnyMenu = false,
    PreventExitingMenu = false,
    DisableBackButton = false,
    MenuToggleKey = nil,
    EnableMenuToggleKeyOnController = false,
    SetDrawOrder = false,
    OffsetX = 0.0,
    OffsetY = 0.0,
    ScreenWidth = 1920.0,
    ScreenHeight = 1080.0,
}

local current = nil          -- the menu that is showing
local alignment = (Config.Menu and Config.Menu.position == 'left') and 'left' or 'right'
local uidMap = {}            -- item uid -> item, for the menu that is showing
local lastKey = nil          -- data last sent to nva_lib (to skip redraws that change nothing)
local lastSig = nil          -- cheap signature of the menu, for the background check
local closeToken = 0
local nui = {}               -- callbacks handed to nva_lib

local function plain(s)
    return (tostring(s or ''):gsub('~[%w_]+~', ''))
end

function MenuController:AddMenu(menu)
    if not self:ContainsMenu(menu) then
        table.insert(self.Menus, menu)
        if not self.MainMenu then self.MainMenu = menu end
    end
end

function MenuController:ContainsMenu(menu)
    for _, m in ipairs(self.Menus) do
        if m == menu then return true end
    end
    return false
end

function MenuController:AddVisibleMenu(menu) self.VisibleMenus[menu] = true end
function MenuController:RemoveVisibleMenu(menu) self.VisibleMenus[menu] = nil end

function MenuController:AddSubmenu(parent, child)
    if not self:ContainsMenu(child) then self:AddMenu(child) end
    child.ParentMenu = parent
end

function MenuController:BindMenuItem(parentMenu, childMenu, menuItem)
    self:AddSubmenu(parentMenu, childMenu)
    self.MenuButtons[menuItem] = childMenu
end

function MenuController:GetCurrentMenu() return current end
function MenuController:IsAnyMenuOpen() return current ~= nil end
function MenuController:AreMenuButtonsEnabled() return current ~= nil and not self.DisableMenuButtons end
function MenuController:GetMenuAlignment() return alignment end
function MenuController:IsDragKeyHeld() return false end
function MenuController:ResetPosition() end
function MenuController:LoadAssets() end
function MenuController:UnloadAssets() end

function MenuController:SetMenuAlignment(value)
    alignment = value == 'left' and 'left' or 'right'
    if current then MenuController:Render(true) end
end

function MenuController:CloseAllMenus()
    if current then current:CloseMenu() end
end

--- Menu position on screen as 0..1 fractions { x, y, w, h }, or nil.
function MenuController:GetMenuRect()
    if not current or GetResourceState('nva_lib') ~= 'started' then return nil end
    return exports.nva_lib:GetMenuRect()
end

-- ---------------------------------------------------------------------------
-- Rendering: turn the showing menu into plain data for nva_lib
-- ---------------------------------------------------------------------------
local palettes = {}

local function Palette(colorType, count)
    local key = colorType == MenuListItem.ColorPanelType.Hair and 'hair' or 'makeup'
    local cached = palettes[key]
    if not cached then
        cached = {}
        local any = false
        for i = 0, 63 do
            local r, g, b
            if key == 'hair' then r, g, b = GetPedHairRgbColor(i) else r, g, b = GetPedMakeupRgbColor(i) end
            r, g, b = tonumber(r) or 0, tonumber(g) or 0, tonumber(b) or 0
            if r + g + b > 0 then any = true end
            cached[i + 1] = { r, g, b }
        end
        if any then palettes[key] = cached end -- don't cache an empty palette (game not ready yet)
    end
    local out = {}
    for i = 1, math.min(count, #cached) do out[i] = cached[i] end
    return out
end

local function BuildItem(item)
    local d = {
        id = item._uid,
        label = tostring(item.Text or ''),
        description = item.Description ~= nil and tostring(item.Description) or nil,
        disabled = not item.Enabled or nil,
        leftIcon = ICON_NAMES[item.LeftIcon],
        rightIcon = ICON_NAMES[item.RightIcon],
    }

    local kind = item._kind
    if kind == 'checkbox' then
        d.type = 'toggle'
        d.checked = item.Checked == true
    elseif kind == 'list' then
        local options = {}
        for i, v in ipairs(item.ListItems or {}) do options[i] = tostring(v) end
        if #options == 0 then options[1] = 'N/A' end
        d.type = 'list'
        d.options = options
        d.index = math.max(1, math.min(#options, math.floor(tonumber(item.ListIndex) or 1)))
        if item.ShowColorPanel then
            d.swatches = Palette(item.ColorPanelColorType, #options)
            d.swatchTitle = item.ColorPanelColorType == MenuListItem.ColorPanelType.Hair and 'Hair colour' or 'Colour'
        end
    elseif kind == 'slider' then
        d.type = 'slider'
        d.min = tonumber(item.Min) or 0
        d.max = tonumber(item.Max) or 10
        d.value = tonumber(item.Position) or 0
        d.divider = item.ShowDivider and true or nil
    elseif kind == 'dynamic' then
        d.type = 'dynamic'
        d.value = tostring(item.CurrentItem or 'N/A')
    else
        local label = item.Label
        local submenu = MenuController.MenuButtons[item] ~= nil
        if label ~= nil and ARROWS[plain(label)] then
            label = nil
            submenu = true
        end
        if label ~= nil and tostring(label) ~= '' then d.rightLabel = tostring(label) end
        d.submenu = submenu or nil
    end
    return d
end

local function BuildData(menu)
    local items, map = {}, {}
    for i, item in ipairs(menu:GetMenuItems()) do
        map[item._uid] = item
        items[i] = BuildItem(item)
    end
    if #items == 0 then
        items[1] = { id = 0, label = 'Nothing available', disabled = true }
    end
    return {
        title = plain(menu.MenuTitle),
        subtitle = tostring(menu.MenuSubtitle or ''),
        position = alignment,
        selected = menu._currentIndex,
        items = items,
    }, map
end

-- Cheap check for the background loop: no list contents, just what usually changes.
local function Signature(menu)
    local parts = { tostring(menu.MenuTitle), tostring(menu.MenuSubtitle), alignment }
    for _, item in ipairs(menu:GetMenuItems()) do
        local list = item.ListItems
        parts[#parts + 1] = table.concat({
            item._uid, tostring(item.Text), tostring(item.Label), tostring(item.Description),
            tostring(item.Enabled), tostring(item.Checked), tostring(item.ListIndex),
            list and #list or '', list and tostring(list[item.ListIndex or 1]) or '',
            tostring(item.Position), tostring(item.Min), tostring(item.Max), tostring(item.CurrentItem),
            tostring(item.LeftIcon), tostring(item.RightIcon), tostring(item.ShowColorPanel),
            MenuController.MenuButtons[item] and '1' or '0',
        }, '\31')
    end
    return table.concat(parts, '\30')
end

--- Send the showing menu to nva_lib. full = open it fresh (selection comes from
--- the menu), otherwise redraw it in place and only if something changed.
function MenuController:Render(full)
    local menu = current
    if not menu then return end

    local data, map = BuildData(menu)
    uidMap = map
    lastSig = Signature(menu)

    local key = json.encode({ data.title, data.subtitle, data.position, data.items })
    if menu._resetSelection then
        menu._resetSelection = false
        full = true
    end

    if full then
        lastKey = key
        exports.nva_lib:OpenMenu(data, nui)
    elseif key ~= lastKey then
        lastKey = key
        -- nva_lib keeps its highlight on refresh, and goes back to the top if the list got shorter
        if menu._currentIndex > #data.items then
            menu._currentIndex = 1
            menu.CurrentIndex = 1
        end
        exports.nva_lib:RefreshMenu(data)
    end
end

function MenuController:_Show(menu)
    if current == menu then
        self:Render(true)
        return
    end
    if current then
        current._visible = false -- replaced without a close event (vMenu draws only one menu)
    end
    closeToken = closeToken + 1
    current = menu
    menu._visible = true
    menu.LeftAligned = alignment == 'left'
    self.VisibleMenus = { [menu] = true }

    menu:MenuOpenEvent(menu) -- may change the items; the menu is drawn afterwards
    if current == menu then
        self:Render(true)
        self:_StartLoop()
    end
end

function MenuController:_Hide(menu)
    if not menu._visible then return end
    menu._visible = false
    if current == menu then
        current = nil
        self.VisibleMenus = {}
        -- If another menu opens right away (submenu / back), nva_lib just shows it.
        -- Otherwise close the UI on the next tick.
        closeToken = closeToken + 1
        local token = closeToken
        CreateThread(function()
            Wait(0)
            if token == closeToken and current == nil then
                lastKey, lastSig, uidMap = nil, nil, {}
                if GetResourceState('nva_lib') == 'started' then exports.nva_lib:CloseMenu() end
            end
        end)
    end
    menu:MenuCloseEvent(menu)
end

-- ---------------------------------------------------------------------------
-- Callbacks from nva_lib
-- ---------------------------------------------------------------------------
local function ItemFor(d)
    if type(d) ~= 'table' or not current then return nil end
    local item = uidMap[d.id]
    if item and item.ParentMenu == current then return item end
    return nil
end

-- After an event: redraw only if the handler changed something (cheap check
-- first, so long lists like ped models stay fast).
local function AfterEvent(menu)
    if current == menu and Signature(menu) ~= lastSig then
        MenuController:Render(false)
    end
end

nui.onHighlight = function(d)
    local menu = current
    if not menu or type(d) ~= 'table' then return end
    menu:SetCurrentIndex(d.index) -- the background check picks up anything a handler changes
end

nui.onSelect = function(d)
    local menu, item = current, ItemFor(d)
    if not item then return end
    if d.index then menu._currentIndex, menu.CurrentIndex = d.index, d.index end
    if not item.Enabled then return end

    local kind = item._kind
    if kind == 'checkbox' then
        if d.checked ~= nil then item.Checked = d.checked == true else item.Checked = not item.Checked end
        menu:CheckboxChangedEvent(item, item:GetIndex(), item.Checked)
    elseif kind == 'list' then
        if d.listIndex then item.ListIndex = tonumber(d.listIndex) or item.ListIndex end
        menu:ListItemSelectEvent(menu, item, item.ListIndex, item:GetIndex())
    elseif kind == 'slider' then
        menu:SliderSelectedEvent(menu, item, item.Position, item:GetIndex())
    elseif kind == 'dynamic' then
        menu:DynamicListItemSelectEvent(menu, item, item.CurrentItem)
    else
        menu:ItemSelectedEvent(item, item:GetIndex())
    end

    local submenu = MenuController.MenuButtons[item]
    if submenu and current == menu then
        menu:CloseMenu()
        submenu:OpenMenu()
        return
    end
    AfterEvent(menu)
end

nui.onListChange = function(d)
    local menu, item = current, ItemFor(d)
    if not item or not item.Enabled then return end

    if item._kind == 'list' then
        local old = item.ListIndex
        local new = math.floor(tonumber(d.index) or old)
        item.ListIndex = new
        menu:ListItemIndexChangeEvent(menu, item, old, new, item:GetIndex())
    elseif item._kind == 'dynamic' and item.Callback then
        local old = item.CurrentItem
        local new = item.Callback(item, (tonumber(d.dir) or 1) < 0)
        item.CurrentItem = new
        menu:DynamicListItemCurrentItemChanged(menu, item, old, new)
    end
    AfterEvent(menu)
end

nui.onSliderChange = function(d)
    local menu, item = current, ItemFor(d)
    if not item or item._kind ~= 'slider' or not item.Enabled then return end
    local old = item.Position
    local new = math.max(item.Min, math.min(item.Max, math.floor(tonumber(d.value) or old)))
    if new ~= old then
        item.Position = new
        menu:SliderItemChangedEvent(menu, item, old, new, item:GetIndex())
    end
    AfterEvent(menu)
end

nui.onBack = function()
    local menu = current
    if not menu or MenuController.DisableBackButton then return end
    if MenuController.PreventExitingMenu and menu.ParentMenu == nil then return end
    menu:GoBack()
end

nui.onDenied = function() end

-- ---------------------------------------------------------------------------
-- While a menu is open: pick up changes made outside events, draw key hints
-- ---------------------------------------------------------------------------
local loopRunning = false
local hints = nil
local hintsKey = nil

local function DrawHints()
    if not (Config.Menu and Config.Menu.keyHints ~= false) then return end
    if not current or not current.EnableInstructionalButtons or IsHudHidden() or IsPauseMenuActive() then return end
    if Noclip and Noclip.IsNoclipActive and Noclip.IsNoclipActive() then return end

    if not hints or not HasScaleformMovieLoaded(hints) then
        hints = RequestScaleformMovie('INSTRUCTIONAL_BUTTONS')
        hintsKey = nil
        return
    end

    local previewing = PedPreview and PedPreview.IsShowing and PedPreview.IsShowing() or false
    local key = tostring(previewing)
    if key ~= hintsKey then
        hintsKey = key
        BeginScaleformMovieMethod(hints, 'CLEAR_ALL')
        EndScaleformMovieMethod()
        local slot = 0
        local function Add(button, text)
            BeginScaleformMovieMethod(hints, 'SET_DATA_SLOT')
            ScaleformMovieMethodAddParamInt(slot)
            ScaleformMovieMethodAddParamTextureNameString(button)
            BeginTextCommandScaleformString('STRING')
            AddTextComponentSubstringPlayerName(Locale and Locale.Translate(text) or text)
            EndTextCommandScaleformString()
            EndScaleformMovieMethod()
            slot = slot + 1
        end
        Add('~INPUT_FRONTEND_ACCEPT~', 'Select')
        Add('~INPUT_FRONTEND_CANCEL~', 'Back')
        if previewing then
            Add('~INPUT_CONTEXT~', 'Rotate Right')
            Add('~INPUT_COVER~', 'Rotate Left')
        end
        BeginScaleformMovieMethod(hints, 'DRAW_INSTRUCTIONAL_BUTTONS')
        ScaleformMovieMethodAddParamInt(0)
        EndScaleformMovieMethod()
    end
    DrawScaleformMovieFullscreen(hints, 255, 255, 255, 255, 0)
end

function MenuController:_StartLoop()
    if loopRunning then return end
    loopRunning = true
    CreateThread(function()
        local nextCheck = 0
        while current do
            if IsEntityDead(PlayerPedId()) then
                current:CloseMenu() -- vMenu closes menus when you die
            else
                DrawHints()
                if GetGameTimer() >= nextCheck then
                    nextCheck = GetGameTimer() + 250
                    if current and Signature(current) ~= lastSig then
                        MenuController:Render(false)
                    end
                end
            end
            Wait(0)
        end
        if hints then
            SetScaleformMovieAsNoLongerNeeded(hints)
            hints = nil
        end
        loopRunning = false
    end)
end

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() and current and GetResourceState('nva_lib') == 'started' then
        exports.nva_lib:CloseMenu()
    end
end)
