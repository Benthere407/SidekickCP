--[[
    Tracked players' saved names (ui.track_names, SidekickCP), on the Standard theme's Tracked players page: a name
    typed in is kept, character-wide, until deleted. A ticked name is tracked whenever that player is near you and not
    in your party or alliance (SidekickCP.lua: auto_track); unticked, it's kept but left alone. Apart from
    ui/window.lua, which is at LuaJIT's limit of 200 locals in one chunk.
]]--

local kit = require('ui.kit')
local lang = require('core.lang')
local util = require('core.util')

local M = {}
local P, S = kit.P, kit.S
local t, f = lang.t, lang.f
local BODY = kit.BODY

local typed = { '' }   -- the name box, this session only

-- A player's name as the game spells it: letters only, the first a capital. nil when it can't be one.
function M.spelled(name)
    name = tostring(name or ''):match('^%s*(.-)%s*$')
    if not name:match('^%a+$') or #name < 3 or #name > 15 then return nil end
    return name:sub(1, 1):upper() .. name:sub(2):lower()
end

-- `h`: ui/window.lua's line, note and subheader. `view.ui.track_names`: { [Name] = included }.
function M.draw(view, pg, act, h)
    h.subheader(pg, 'SAVED NAMES')
    local cy = h.line(pg, t('Name'), t('Type a player\'s name and Add: it\'s kept until you delete it. Ticked names are '
        .. 'tracked whenever that player is near you and not in your party or alliance.'))
    local bw = kit.button_width(t('Add'))
    local fw = S(200)
    local fx = pg.right - bw - S(8) - fw
    kit.input('##sk_track_name', fx, cy, fw, typed, 16, t('Player name'))
    local name = M.spelled(typed[1])
    if kit.button('##sk_track_add', pg.right - bw, cy, t('Add'), 'accent', name ~= nil, pg.alpha) and name then
        act.save_track(name, true)
        typed[1] = ''
    end

    local names = view.ui.track_names or {}
    local list = util.sorted_keys(names)
    if not list[1] then
        h.note(pg, t('No saved names yet.'), P.faint)
        return
    end
    -- Who's tracked now, and who's in your party or alliance.
    local now = {}
    for _, group in ipairs({ view.party or {}, view.alliance or {} }) do
        for _, p in ipairs(group) do
            if p.tracked then now[p.name] = p.away and 'tracked, out of range' or 'tracked'
            elseif p.kind ~= 'tracked' and p.kind ~= 'self' then now[p.name] = now[p.name] or 'in your party' end
        end
    end
    local px = S(BODY)
    for _, n in ipairs(list) do
        local row_y = h.line(pg, nil, nil)
        local on, flipped = kit.checkbox('##sk_track_inc_' .. n, pg.lx, row_y, names[n] == true, true, pg.alpha)
        if flipped then act.save_track(n, on) end
        kit.tip(t('Ticked: tracked whenever they\'re near you. Unticked: kept here, not tracked.'))
        local del = t('Delete')
        local dw = kit.button_width(del)
        if kit.button('##sk_track_del_' .. n, pg.right - dw, row_y, del, 'ghost', true, pg.alpha) then
            act.forget_track(n)
        end
        kit.tip(f('Remove %s from the saved names (and stop tracking them).', n))
        local lx = pg.lx + S(kit.CB) + S(10)
        local state = now[n] or (names[n] and 'not near you' or 'off')
        local s = n .. '   ' .. t(state)
        kit.text_mid(pg.dl, lx, row_y, kit.fit(s, pg.right - dw - S(12) - lx, kit.fonts.text, px),
            names[n] and P.text or P.dim, kit.fonts.text, px, pg.alpha)
    end
end

return M
