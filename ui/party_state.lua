--[[
    The Standard theme's Party State window (Classic's /sk hud table) and the Settings sidebar's TOOLS, apart from
    ui/window.lua, which is at LuaJIT's limit of 200 locals in one chunk.
]]--

local imgui = require('imgui')
local kit = require('ui.kit')
local lang = require('core.lang')

local M = {}
local P, S = kit.P, kit.S
local t, game_text = lang.t, lang.text
local BODY, NAV_H, PAD = kit.BODY, 28, 18  -- as ui/window.lua's

-- A tool's line in the sidebar's TOOLS: a dot, teal while `lit` (a ring while false, none for a one-off), its name.
-- Returns whether it was clicked.
function M.tool_item(id, label, help, x, y, w, lit)
    local dl, ih = imgui.GetWindowDrawList(), S(NAV_H)
    local hovered, clicked = kit.hit('##sk_tool_' .. id, x, y, w, ih)
    if hovered then
        kit.fill(dl, x, y, w, ih, P.hover, 0, 0.7)
        kit.tooltip(t(help))
    end
    local cy, dx = y + ih / 2, x + S(PAD) + S(4)
    if lit == true then kit.circle(dl, dx, cy, S(3.5), P.teal)
    elseif lit == false then kit.ring(dl, dx, cy, S(3.5), P.faint) end
    local px = S(BODY + 0.5)
    kit.text_mid(dl, x + S(PAD) + S(16), cy, kit.fit(t(label), w - S(PAD) * 2 - S(16), kit.fonts.text, px),
        hovered and P.white or P.text, kit.fonts.text, px)
    return clicked
end

-- The HUD menu's windows and debug tools, under the pages (yours only): as many as fit above SETUP.
M.TOOLS = {
    { id = 'party_state', label = 'Party State', help = 'The party table: HP, MP, TP, buffs, distance and status of everyone.',
      lit = function (view) return view.ui.party_state == true end,
      click = function (view, act) act.set('ui.party_state', not view.ui.party_state) end },
    { id = 'queue', label = 'Action Queue', help = 'Casting now, your held command, and what Sidekick will do next (/sk queue).',
      lit = function (view) return view.ui.queue_window == true end,
      click = function (view, act) act.set('ui.queue_window', not view.ui.queue_window) end },
    { id = 'widget', label = 'Widget', help = 'The small floating window: start/stop and status (/sk widget).',
      lit = function (view) return view.ui.widget == true end,
      click = function (view, act) act.set('ui.widget', not view.ui.widget) end },
    { id = 'debug', label = 'Debug mode', help = 'Print each action Sidekick sends, and why, to chat.',
      lit = function (view) return view.log == true end,
      click = function (view, act) act.log(not view.log) end },
    { id = 'state', label = 'Print state', help = 'Print what Sidekick sees and would do now to chat (/sk state).',
      click = function (_, _, command) command('/sk state') end },
    { id = 'catalog', label = 'Print catalog', help = 'Print every action Sidekick knows for your jobs to chat (/sk catalog).',
      click = function (_, _, command) command('/sk catalog') end },
    { id = 'alt', label = 'Other sessions', help = 'Open another character\'s Sidekick Settings on this PC (/sk alt).',
      click = function (_, _, command) command('/sk alt') end },
}

-- Party State, Classic's /sk hud table in a window of its own (the HUD menu's Party State; ui.party_state): each
-- member's slot, name, job, HP, MP, TP, buffs (all of them on hover), distance and status; your pet under you, then
-- the alliance's other parties and tracked players. HP at 50% or under and MP at 40% or under in red.
local PS_COLUMNS = { { 'Slot', 42 }, { 'Name', 150 }, { 'Job', 110 }, { 'HP', 52 }, { 'MP', 52 }, { 'TP', 46 },
                     { 'Buffs', 230 }, { 'Distance', 72 }, { 'Status', 96 } }
local PS_TABLE = (ImGuiTableFlags_Borders or 0) + (ImGuiTableFlags_RowBg or 0) + (ImGuiTableFlags_SizingFixedFit or 0)
local PS_FIXED = ImGuiTableColumnFlags_WidthFixed or 0
local PS_COLOURS = {
    { ImGuiCol_WindowBg, kit.rgba(P.bg, 0.96) }, { ImGuiCol_Border, kit.rgba(P.border) },
    { ImGuiCol_TitleBg, kit.rgba(P.side) }, { ImGuiCol_TitleBgActive, kit.rgba(P.accent_bg) },
    { ImGuiCol_TitleBgCollapsed, kit.rgba(P.side) }, { ImGuiCol_Text, kit.rgba(P.text) },
    { ImGuiCol_TableHeaderBg, kit.rgba(P.accent_bg) }, { ImGuiCol_TableBorderStrong, kit.rgba(P.border) },
    { ImGuiCol_TableBorderLight, kit.rgba(P.line) }, { ImGuiCol_TableRowBgAlt, kit.rgba(P.hover, 0.6) },
    { ImGuiCol_ResizeGrip, { 0, 0, 0, 0 } },
}

local function ps_esc(s) return (tostring(s):gsub('%%', '%%%%')) end  -- ImGui's Text takes a printf format
local function ps_cell(s, hex) imgui.TableNextColumn(); imgui.TextColored(kit.rgba(hex or P.text), ps_esc(s)) end

local function ps_status(p)
    if not p.alive and not p.away then return t('Dead') end
    if p.away then return p.kind == 'tracked' and t('Out of range') or t('Away') end
    if p.session then return p.session.running and t('SK running') or t('SK stopped') end
    return '--'
end

local function ps_row(slot, hex, p, job)
    imgui.TableNextRow()
    ps_cell(slot, hex)
    ps_cell(p.name and game_text(p.name) or '--', hex)
    ps_cell(job and (job:gsub(' ', '')) or '--', hex)
    ps_cell(p.hpp and ('%d%%'):format(p.hpp) or '--', (p.hpp or 100) <= 50 and P.rose or hex)
    local mp = p.uses_mp
    ps_cell(mp and ('%d%%'):format(p.mpp or 0) or '--', mp and (p.mpp or 100) <= 40 and P.rose or hex)
    ps_cell(p.kind ~= 'tracked' and p.tp and tostring(p.tp) or '--', hex)
    ps_cell(p.buffs and p.buffs ~= '' and p.buffs or '--', hex)
    if p.buffs_all and p.buffs_all ~= '' and imgui.IsItemHovered() then imgui.SetTooltip(ps_esc(p.buffs_all)) end
    ps_cell(p.dist and p.dist ~= '' and p.dist or '--', hex)
    ps_cell(p.status_text or ps_status(p), hex)
end

function M.render(view, act)
    local open = { true }
    imgui.SetNextWindowPos({ 200, 200 }, ImGuiCond_FirstUseEver)
    local vars = kit.push_style(PS_COLOURS, ImGuiStyleVar_WindowRounding, S(5), ImGuiStyleVar_WindowPadding, { S(10), S(8) })
    local ok, err, in_table = true, nil, false
    if imgui.Begin(t('Sidekick: Party State') .. '###sk_party_state', open,
            ImGuiWindowFlags_AlwaysAutoResize + ImGuiWindowFlags_NoCollapse) then
        ok, err = pcall(function ()
            local last = view.recent and view.recent[1]
            imgui.TextColored(kit.rgba(P.text2), ps_esc(table.concat({
                t('Sidekick') .. ': ' .. (view.status and view.status.running and t('running') or t('stopped')),
                t('Action') .. ': ' .. (last and last.text or t('None')),
                t('Target') .. ': ' .. (view.bt and game_text(view.bt.name) or t('None')),
            }, '     ')))
            if imgui.BeginTable('##sk_ps_table', #PS_COLUMNS, PS_TABLE) then
                in_table = true
                for _, col in ipairs(PS_COLUMNS) do imgui.TableSetupColumn(t(col[1]), PS_FIXED, S(col[2])) end
                imgui.TableHeadersRow()
                for _, p in ipairs(view.party or {}) do
                    if p.kind ~= 'tracked' then
                        ps_row(p.tag .. (p.kind == 'trust' and '^' or ''), P.text, p, p.kind == 'self' and view.job or p.job)
                        if p.kind == 'self' and view.pet then
                            local pet = view.pet
                            ps_row(t('PET'), P.dim, { name = pet.name, hpp = pet.hpp, mpp = pet.mpp, uses_mp = pet.uses_mp,
                                                      tp = pet.tp, dist = pet.dist, alive = true, status_text = '--' })
                        end
                    end
                end
                for _, p in ipairs(view.alliance or {}) do
                    ps_row(p.tag, p.tag:sub(1, 1) == 'B' and P.accent or P.teal, p, p.job)
                end
                for _, p in ipairs(view.party or {}) do
                    if p.kind == 'tracked' then ps_row(p.tag, P.amber, p, p.job) end
                end
                in_table = false
                imgui.EndTable()
            end
            imgui.TextColored(kit.rgba(P.accent), ps_esc(t('Alliance B')))
            imgui.SameLine(0, S(16))
            imgui.TextColored(kit.rgba(P.teal), ps_esc(t('Alliance C')))
            imgui.SameLine(0, S(16))
            imgui.TextColored(kit.rgba(P.amber), ps_esc(t('Tracked')))
            imgui.SameLine(0, S(16))
            imgui.TextColored(kit.rgba(P.dim), ps_esc(t('Pet')))
            imgui.SameLine(0, S(16))
            imgui.TextColored(kit.rgba(P.text2), ps_esc(t('^ Trust')))
        end)
        if in_table then imgui.EndTable() end  -- an error mid-table: ImGui stays balanced
    end
    imgui.End()
    kit.pop_style(PS_COLOURS, vars)
    if not open[1] then act.set('ui.party_state', false) end
    if not ok then return err end
end

return M
