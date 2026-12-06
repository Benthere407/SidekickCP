--[[
    Action Queue (ui.queue_window, SidekickCP): a small window of what automation is doing, in order.
      Now    - the spell being cast (Sidekick's, or yours), else how long until the server takes the next command.
      Held   - your own command held while Sidekick was busy (core/hold.lua), and the seconds before it's dropped.
      Next   - what Sidekick would send next as things stand now, and why; while it casts, what it would pick if the
               cast landed now. Your held command goes ahead of it.
      Sent   - the last few actions sent.
    Drawn by SidekickCP.lua in any theme, from a plain table (`d`), so it needs no view.
]]--

local imgui = require('imgui')
local kit = require('ui.kit')

local M = {}
local P = kit.P
local SENT_SHOWN = 4

local COLOURS = {
    { ImGuiCol_WindowBg, kit.rgba(P.bg, 0.92) }, { ImGuiCol_Border, kit.rgba(P.border) },
    { ImGuiCol_TitleBg, kit.rgba(P.side) }, { ImGuiCol_TitleBgActive, kit.rgba(P.accent_bg) },
    { ImGuiCol_TitleBgCollapsed, kit.rgba(P.side) }, { ImGuiCol_Text, kit.rgba(P.text) },
}

local function esc(s) return (tostring(s):gsub('%%', '%%%%')) end  -- ImGui's Text takes a printf format

local function label(hex, s)
    imgui.TextColored(kit.rgba(hex), esc(s))
    imgui.SameLine(64)
end

-- 'Cure IV -> Benthere'
local function aimed(e)
    if not e then return '' end
    return (e.action or e.command or '?') .. (e.target and (' -> ' .. e.target) or '')
end

local function line(hex, s, why)
    imgui.TextColored(kit.rgba(hex), esc(s))
    if why and why ~= '' then
        imgui.SameLine()
        imgui.TextColored(kit.rgba(P.faint), esc('(' .. why .. ')'))
    end
end

-- `d` = { running, halted, casting, landing (Sidekick's sent entry while it lands), wait (seconds), held =
-- { command, left } or nil, intent (entry) or nil, why, after (entry: the pick were the cast done) or nil, sent =
-- { entries, newest first }, now }. `close`: called when the window's X is clicked. Returns an error, or nil.
function M.render(d, close)
    local open = { true }
    imgui.SetNextWindowPos({ 260, 260 }, ImGuiCond_FirstUseEver)
    imgui.SetNextWindowSize({ 380, 180 }, ImGuiCond_FirstUseEver)
    local vars = kit.push_style(COLOURS, ImGuiStyleVar_WindowRounding, 5, ImGuiStyleVar_WindowPadding, { 10, 8 })
    local ok, err = true, nil
    if imgui.Begin('SidekickCP: Action Queue###sk_queue_window', open, ImGuiWindowFlags_NoCollapse) then
        ok, err = pcall(function ()
            if not d.running then
                imgui.TextColored(kit.rgba(P.dim), 'Automation stopped: what it would do if started')
            elseif d.halted then
                imgui.TextColored(kit.rgba(P.amber), esc('Paused: ' .. d.halted))
            end

            label(P.text2, 'Now')
            if d.casting then
                line(P.teal, 'Casting ' .. (d.landing and aimed(d.landing) or '(yours)'), d.landing and d.landing.why)
            elseif (d.wait or 0) > 0.05 then
                line(P.dim, ('Waiting %.1f s'):format(d.wait), 'lockout after the last action')
            else
                line(P.dim, 'Ready')
            end

            label(P.text2, 'Held')
            if d.held then
                line(P.amber, d.held.command, ('yours, first; dropped in %.0f s'):format(math.max(0, d.held.left)))
            else
                line(P.faint, 'none')
            end

            label(P.text2, 'Next')
            local nxt = d.after or d.intent
            if nxt then
                line(P.text, aimed(nxt), (nxt.behavior and (nxt.behavior .. ': ') or '') .. (nxt.why or ''))
                if d.held then
                    imgui.SameLine()
                    imgui.TextColored(kit.rgba(P.faint), 'after held')
                end
            else
                line(P.faint, d.why or 'nothing to do')
            end

            if d.sent and d.sent[1] then
                imgui.Separator()
                for i = 1, math.min(SENT_SHOWN, #d.sent) do
                    local e = d.sent[i]
                    imgui.TextColored(kit.rgba(P.faint), esc(('%4.0fs ago'):format(math.max(0, d.now - (e.at or d.now)))))
                    imgui.SameLine(72)
                    imgui.TextColored(kit.rgba(i == 1 and P.text2 or P.dim), esc(aimed(e)))
                end
            end
        end)
    end
    imgui.End()
    kit.pop_style(COLOURS, vars)
    if not open[1] then close() end
    if not ok then return err end
end

return M
