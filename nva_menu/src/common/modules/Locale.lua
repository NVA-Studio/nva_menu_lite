-- English-only stand-in for vMenu-lua's Locale module.
-- Notification.lua (from vMenu-lua) calls Locale.Translate / Locale.ForScaleform;
-- nva_menu is English only, so both just return the text unchanged.

Locale = {}

function Locale.Translate(text)
    return text
end

function Locale.ForScaleform(text)
    return text
end
