-- Text input (client)
--
-- The vMenu feature files ask for text with GTA's on-screen keyboard:
--   DisplayOnscreenKeyboard(...)
--   while UpdateOnscreenKeyboard() == 0 do Wait(0) end
--   local text = GetOnscreenKeyboardResult()
-- GTA's keyboard clashes with nva_lib holding the keyboard (Backspace would
-- also go back in the menu, Enter would select again), so inside this
-- resource those three natives are replaced with nva_lib's own text box.
-- The feature files don't need any changes. Other resources are not affected.

local state = 3   -- like the native: 0 = typing, 1 = done, 2 = cancelled, 3 = not active
local result = nil

-- Title for the box: the menu option the player just selected, e.g. "Spawn Vehicle By Name".
local function CurrentOptionText()
    local menu = MenuController and MenuController:GetCurrentMenu()
    local item = menu and menu:GetMenuItems()[menu._currentIndex]
    local text = item and item.Text and tostring(item.Text):gsub('~[%w_]+~', '')
    if text and text ~= '' then return text end
    return nil
end

local pendingTitle = nil

--- Ask for text with nva_lib. opts = { title, default, maxLength }
--- Must run inside a thread; returns the text, or nil if cancelled.
function NVA_GetUserInput(opts)
    opts = opts or {}
    pendingTitle = opts.title
    DisplayOnscreenKeyboard(1, 'FMMC_KEY_TIP8', '', opts.default or '', '', '', '', opts.maxLength or 64)
    while UpdateOnscreenKeyboard() == 0 do Wait(0) end
    return GetOnscreenKeyboardResult()
end

function DisplayOnscreenKeyboard(_, _, _, defaultText, _, _, _, maxLength)
    if GetResourceState('nva_lib') ~= 'started' then
        state, result = 2, nil
        return
    end
    state, result = 0, nil
    exports.nva_lib:OpenInput({
        title = pendingTitle or CurrentOptionText() or 'Enter text',
        default = defaultText ~= nil and tostring(defaultText) or '',
        maxLength = tonumber(maxLength) or 64,
        position = MenuController and MenuController:GetMenuAlignment() or 'right',
    }, {
        onSubmit = function(text)
            result = tostring(text or '')
            state = 1
        end,
        onCancel = function()
            result = nil
            state = 2
        end,
    })
    pendingTitle = nil
end

function UpdateOnscreenKeyboard()
    return state
end

function GetOnscreenKeyboardResult()
    return result
end

function CancelOnscreenKeyboard()
    if state == 0 and GetResourceState('nva_lib') == 'started' then
        exports.nva_lib:CloseInput()
    end
end
