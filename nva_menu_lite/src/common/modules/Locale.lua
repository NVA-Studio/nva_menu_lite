-- Stand-in for vMenu-lua's Locale module, backed by nva_lib's translations.
-- Menus are translated by nva_lib when it draws them. This covers the text
-- that GTA draws (notifications, subtitles, help text), using the same
-- locales/<lang>.json files.

Locale = {}

local function lookup(text)
    local ok, out = pcall(function() return exports.nva_lib:Translate(text) end)
    if ok and type(out) == 'string' then return out end
    return text
end

function Locale.Translate(text)
    if type(text) ~= 'string' or text == '' then return text end
    local out = lookup(text)
    if out ~= text then return out end
    -- "~b~Message": try again without the leading colour codes
    local codes, rest = text:match('^(~.-~)(.+)$')
    if codes then return codes .. lookup(rest) end
    return text
end

function Locale.ForScaleform(text)
    return Locale.Translate(text)
end
