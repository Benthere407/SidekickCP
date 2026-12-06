--[[
    Action Queue (ui.queue_window, SidekickCP): what automation is doing, in Sidekick Settings' look (its fonts, colours
    and section headers), one section per character: yours first, then each other SidekickCP session on this PC that
    publishes its queue (core/share.lua's `queue` line).
      Now    - the spell being cast (Sidekick's, or yours), else how long until the server takes the next command.
      Held   - your own command held while Sidekick was busy (core/hold.lua), and the seconds before it's dropped.
      Next   - what Sidekick would send next as things stand now, and why; while it casts, what it would pick if the
               cast landed now. A held command goes ahead of it.
      Sent   - yours only: the last few actions sent.
    Drawn by SidekickCP.lua in any theme from plain tables (M.state), so it needs no view.
]]--

local imgui = require('imgui')
local kit = require('ui.kit')

local M = {}
local P, S = kit.P, kit.S
local SENT_SHOWN = 4
local W = 420            -- the window's width, unscaled
local PAD, ROW, SUB, HEAD, SENT = 16, 26, 34, 44, 21  -- unscaled: padding and each line's height
local LABEL_W = 58

-- What section `name` shows, from the snapshot and status: { name, running, halted, now = { text, why, tone },
-- held = { text, left } or nil, next = { text, why } or nil, idle (why nothing is next), sent = { { text, ago } } }.
-- `x`: { status, hold, engine, model, mem }. Strings and numbers only: it's published for the other sessions too.
local function aimed(e)
    if not e then return nil end
    return (e.action or e.command or '?') .. (e.target and (' > ' .. e.target) or '')
end

function M.state(g, x)
    local status, mem = x.status, x.mem
    local d = { name = g.me and g.me.name or '?', running = status.running == true,
                halted = status.running and x.model.halted(g) or nil }
    if g.casting then
        local e = x.model.landing(status, g)
        d.now = { text = 'Casting ' .. (e and aimed(e) or '(yours)'), why = e and e.why or nil, tone = 'cast' }
    else
        local wait = x.engine.wait_left(g, mem)
        d.now = wait > 0.05 and { text = ('Waiting %.1f s'):format(wait), why = 'lockout after the last action', tone = 'wait' }
            or { text = 'Ready', tone = 'ready' }
    end
    local h = x.hold.peek(g.now)
    if h then d.held = { text = h.command, left = math.max(0, math.floor(h.left + 0.5)) } end
    local nxt = status.after or status.intent
    if nxt then
        d.next = { text = aimed(nxt), why = (nxt.behavior and (nxt.behavior .. ': ') or '') .. (nxt.why or '') }
    else
        d.idle = status.why or 'nothing to do'
    end
    d.sent = {}
    for i = 1, math.min(SENT_SHOWN, #(status.sent or {})) do
        local e = status.sent[i]
        d.sent[i] = { text = aimed(e), ago = math.max(0, math.floor(g.now - (e.at or g.now) + 0.5)) }
    end
    return d
end

-- The section's lines, each { kind, h, ... }: its header, a paused or stopped note, Now, Held, Next, then Sent.
local function lines_of(d, mine)
    local out = {}
    local function add(l) out[#out + 1] = l end
    add({ kind = 'sub', h = SUB, text = tostring(d.name or '?') .. (mine and '  (you)' or '') })
    if not d.running then add({ kind = 'note', h = ROW, text = 'Stopped: what it would do if started', color = P.dim })
    elseif d.halted then add({ kind = 'note', h = ROW, text = 'Paused: ' .. tostring(d.halted), color = P.amber }) end
    local now = type(d.now) == 'table' and d.now or { text = '?' }
    add({ kind = 'row', h = ROW, label = 'Now', text = now.text, why = now.why,
          color = now.tone == 'cast' and P.teal or now.tone == 'ready' and P.text2 or P.dim })
    local held = type(d.held) == 'table' and d.held
    add({ kind = 'row', h = ROW, label = 'Held', text = held and held.text or 'none',
          why = held and ('goes first; dropped in %s s'):format(tostring(held.left)) or nil,
          color = held and P.amber or P.faint })
    local nxt = type(d.next) == 'table' and d.next
    add({ kind = 'row', h = ROW, label = 'Next', text = nxt and nxt.text or tostring(d.idle or 'nothing to do'),
          why = nxt and nxt.why or nil, color = nxt and P.text or P.faint })
    if mine and type(d.sent) == 'table' and d.sent[1] then
        add({ kind = 'gap', h = 6 })
        for _, s in ipairs(d.sent) do add({ kind = 'sent', h = SENT, text = s.text, ago = s.ago }) end
    end
    return out
end

local COLOURS = { { ImGuiCol_WindowBg, kit.rgba(P.bg, 0.96) }, { ImGuiCol_Border, kit.rgba(P.border) } }
local FLAGS = (ImGuiWindowFlags_NoTitleBar or 0) + (ImGuiWindowFlags_NoResize or 0) + (ImGuiWindowFlags_NoScrollbar or 0)
    + (ImGuiWindowFlags_NoCollapse or 0) + (ImGuiWindowFlags_NoScrollWithMouse or 0)

local function draw(dl, x0, y0, w, sections)
    local lx, right = x0 + S(PAD), x0 + w - S(PAD)
    local body, small = S(kit.BODY), S(kit.SMALL)
    -- Header: the title, and close.
    local cy = y0 + S(HEAD) / 2
    kit.text_mid(dl, lx, cy, 'Action Queue', P.white, kit.fonts.semi, S(kit.BODY + 1))
    local box = S(22)
    local hovered, clicked = kit.hit('##sk_queue_close', right - box, cy - box / 2, box, box)
    kit.icon(dl, 'close', right - box / 2, cy, box * 0.62, hovered and P.rose or P.dim)
    kit.line(dl, x0, y0 + S(HEAD), x0 + w, y0 + S(HEAD), P.line)
    local y = y0 + S(HEAD) + S(4)
    for _, sec in ipairs(sections) do
        for _, l in ipairs(sec.lines) do
            local lh = S(l.h)
            local mid = y + lh / 2
            if l.kind == 'sub' then
                local spacing = math.max(1, S(1.2))
                local tw = kit.text_spaced(dl, lx, mid + S(3), string.upper(l.text), P.teal, kit.fonts.semi_italic, small, spacing)
                if right > lx + tw + S(10) then kit.line(dl, lx + tw + S(10), mid + S(3), right, mid + S(3), P.teal, 0.35) end
            elseif l.kind == 'note' then
                kit.text_mid(dl, lx, mid, kit.fit(l.text, right - lx, kit.fonts.text, small), l.color, kit.fonts.text, small)
            elseif l.kind == 'row' then
                kit.text_mid(dl, lx, mid, l.label, P.text2, kit.fonts.semi, body)
                local vx = lx + S(LABEL_W)
                local text = kit.fit(tostring(l.text or ''), right - vx, kit.fonts.text, body)
                kit.text_mid(dl, vx, mid, text, l.color, kit.fonts.text, body)
                local tw = kit.measure(text, kit.fonts.text, body)
                local wx = vx + tw + S(10)
                if l.why and l.why ~= '' and right - wx > S(30) then
                    kit.text_mid(dl, wx, mid, kit.fit(tostring(l.why), right - wx, kit.fonts.text, small), P.faint,
                        kit.fonts.text, small)
                end
            elseif l.kind == 'sent' then
                kit.text_mid(dl, lx, mid, ('%ss ago'):format(tostring(l.ago)), P.faint, kit.fonts.text, small)
                local vx = lx + S(LABEL_W)
                kit.text_mid(dl, vx, mid, kit.fit(tostring(l.text or ''), right - vx, kit.fonts.text, small), P.dim,
                    kit.fonts.text, small)
            end
            y = y + lh
        end
        y = y + S(6)
    end
    return clicked
end

-- `mine`: M.state's for you; `others`: { name = M.state's (as published) }. `close`: called when close is clicked.
-- Returns an error, or nil.
function M.render(mine, others, close)
    local sections = { { lines = lines_of(mine, true) } }
    local names = {}
    for name, d in pairs(others or {}) do if type(d) == 'table' then names[#names + 1] = name end end
    table.sort(names)
    for _, name in ipairs(names) do
        local d = others[name]
        d.name = d.name or name
        sections[#sections + 1] = { lines = lines_of(d, false) }
    end
    local h = HEAD + 4
    for _, sec in ipairs(sections) do
        for _, l in ipairs(sec.lines) do h = h + l.h end
        h = h + 6
    end
    h = h + PAD / 2
    local w = S(W)
    imgui.SetNextWindowPos({ 260, 260 }, ImGuiCond_FirstUseEver)
    imgui.SetNextWindowSize({ w, S(h) }, ImGuiCond_Always)
    local vars = kit.push_style(COLOURS, ImGuiStyleVar_WindowRounding, S(10), ImGuiStyleVar_WindowPadding, { 0, 0 },
        ImGuiStyleVar_WindowBorderSize, 1)
    local ok, err, closed = true, nil, false
    if imgui.Begin('SidekickCP: Action Queue###sk_queue_window', { true }, FLAGS) then
        ok, err = pcall(function ()
            local x0, y0 = imgui.GetCursorScreenPos()
            closed = draw(imgui.GetWindowDrawList(), x0, y0, w, sections)
        end)
    end
    imgui.End()
    kit.pop_style(COLOURS, vars)
    if closed then close() end
    if not ok then return err end
end

return M
