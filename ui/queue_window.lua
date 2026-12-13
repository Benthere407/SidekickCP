--[[
    Action Queue (ui.queue_window, SidekickCP): what automation is doing, in Sidekick Settings' look (its fonts, colours
    and section headers), one section per character: yours first, then each other SidekickCP session on this PC that
    publishes its queue (core/share.lua's `queue` line).
      Now    - the spell being cast (Sidekick's, or yours), else how long until the server takes the next command.
      Next   - your own command held while Sidekick was busy (core/hold.lua), and the seconds before it's dropped:
               it goes next. Else what Sidekick would send next as things stand now, and why; while it casts, what it
               would pick if the cast landed now.
      Then   - with one of yours held, what Sidekick would send after it.
      Sent   - yours only: the last few actions sent.
    Drawn by SidekickCP.lua in any theme from plain tables (M.state), so it needs no view.
]]--

local imgui = require('imgui')
local kit = require('ui.kit')
local util = require('core.util')

local M = {}
local P = kit.P
-- This window's own scale (ui.queue_scale, 50-200%) on top of Sidekick Settings' (kit.scale): set each frame.
local qs = 1
local function S(n) return util.round(n * kit.scale * qs) end
local function two(a, b)
    if type(a) == 'table' or type(a) == 'userdata' then return a.x or a[1], a.y or a[2] end
    return a, b
end
local MIN_W, MIN_H = 170, 120  -- the smallest it may be dragged, unscaled
local SENT_SHOWN = 4
local W = 320            -- the window's width until dragged, unscaled
local PAD, ROW, SUB, HEAD, SENT = 10, 20, 26, 34, 17  -- unscaled: padding and each line's height
local STACK = 28         -- the header's second line, for the scale box, when the window's too narrow for one line
local LABEL_W = 42
local STEP_W, CLOSE_W, GAP = 96, 22, 8  -- the scale box's width, close's, and the gap beside each
local TITLE = 'Action Queue'

-- Whether the scale box goes under the title: the window `w` wide (scaled) can't fit title, box and close on one line.
local function stacked(w)
    local tw = kit.measure(TITLE, kit.fonts.semi, S(kit.BODY + 1))
    return w < tw + S(PAD * 2 + GAP * 2 + STEP_W + CLOSE_W)
end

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

-- The section's lines, each { kind, h, ... }: its header, a paused or stopped note, Now, Next (a held command of
-- yours, then Sidekick's pick as Then), then Sent.
local function lines_of(d, mine)
    local out = {}
    local function add(l) out[#out + 1] = l end
    add({ kind = 'sub', h = SUB, text = tostring(d.name or '?') .. (mine and ' (you)' or '') })
    if not d.running then add({ kind = 'note', h = ROW, text = 'Stopped: what it would do if started', color = P.dim })
    elseif d.halted then add({ kind = 'note', h = ROW, text = 'Paused: ' .. tostring(d.halted), color = P.amber }) end
    local now = type(d.now) == 'table' and d.now or { text = '?' }
    add({ kind = 'row', h = ROW, label = 'Now', text = now.text, why = now.why,
          color = now.tone == 'cast' and P.teal or now.tone == 'ready' and P.text2 or P.dim })
    local held = type(d.held) == 'table' and d.held
    if held then
        add({ kind = 'row', h = ROW, label = 'Next', text = held.text,
              why = ('yours, held: dropped in %s s'):format(tostring(held.left)), color = P.amber })
    end
    local nxt = type(d.next) == 'table' and d.next
    add({ kind = 'row', h = ROW, label = held and 'Then' or 'Next', text = nxt and nxt.text or tostring(d.idle or 'nothing to do'),
          why = nxt and nxt.why or nil, color = nxt and (held and P.dim or P.text) or P.faint })
    if mine and type(d.sent) == 'table' and d.sent[1] then
        add({ kind = 'gap', h = 4 })
        for _, s in ipairs(d.sent) do add({ kind = 'sent', h = SENT, text = s.text, ago = s.ago }) end
    end
    return out
end

-- ImGui's own resize grip stays unseen: the triangle is drawn over it.
local COLOURS = { { ImGuiCol_WindowBg, kit.rgba(P.bg, 0.96) }, { ImGuiCol_Border, kit.rgba(P.border) },
                  { ImGuiCol_ResizeGrip, { 0, 0, 0, 0 } }, { ImGuiCol_ResizeGripHovered, { 0, 0, 0, 0 } },
                  { ImGuiCol_ResizeGripActive, { 0, 0, 0, 0 } } }
local FLAGS = (ImGuiWindowFlags_NoTitleBar or 0) + (ImGuiWindowFlags_NoScrollbar or 0)
    + (ImGuiWindowFlags_NoCollapse or 0) + (ImGuiWindowFlags_NoScrollWithMouse or 0)

local rescale  -- a scale picked this frame, for render to keep

local function draw(dl, x0, y0, w, sections, stack)
    local lx, right = x0 + S(PAD), x0 + w - S(PAD)
    local body, small = S(kit.BODY), S(kit.SMALL)
    -- Header: the title, and close; the scale box beside them, or under the title when the window is narrow.
    local cy = y0 + S(HEAD) / 2
    kit.text_mid(dl, lx, cy, TITLE, P.white, kit.fonts.semi, S(kit.BODY + 1))
    local box = S(CLOSE_W)
    local hovered, clicked = kit.hit('##sk_queue_close', right - box, cy - box / 2, box, box)
    kit.icon(dl, 'close', right - box / 2, cy, box * 0.62, hovered and P.rose or P.dim)
    kit.tip('Close')
    -- This window's scale, as Sidekick Settings': < 100% >, 50% to 200% in steps of 5; click the % to type one.
    local scale = math.floor(qs * 100 + 0.5)
    local bw, bh, g = S(STEP_W), S(24), S(22)
    local bx = right - box - S(GAP) - bw
    if stack then bx, cy = lx, y0 + S(HEAD) + S(STACK) / 2 - S(4) end
    kit.outline(dl, bx, cy - bh / 2, bw, bh, P.border, S(6))
    local new
    local function arrow(id, ax, glyph, delta, help)
        local over, hit = kit.hit(id, ax, cy - g / 2, g, g)
        kit.tip(help)
        kit.icon(dl, glyph, ax + g / 2, cy, S(14), over and P.white or P.dim)
        if hit then new = scale + delta end
    end
    arrow('##sk_queue_smaller', bx + S(1), 'left', -5, 'Smaller')
    arrow('##sk_queue_bigger', bx + bw - g - S(1), 'right', 5, 'Bigger')
    local vx, vw = bx + g + S(1), bw - 2 * g - S(2)
    local over, typing = kit.hit('##sk_queue_scale_value', vx, cy - g / 2, vw, g)
    kit.tip('Click to type a scale (50% to 200%)')
    if over then kit.fill(dl, vx, cy - g / 2, vw, g, P.hover, S(3)) end
    kit.text_centred(dl, bx + bw / 2, cy, ('%d%%'):format(scale), P.text, kit.fonts.text, S(kit.SMALL))
    local typed = kit.typed('##sk_queue_scale_value', typing, scale, 50, 200)
    if typed then new = typed end
    if new then rescale = util.clamp(new, 50, 200) end
    local head = S(HEAD + (stack and STACK or 0))
    kit.line(dl, x0, y0 + head, x0 + w, y0 + head, P.line)
    local y = y0 + head + S(2)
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
        y = y + S(4)
    end
    return clicked
end

-- `mine`: M.state's for you; `others`: { name = M.state's (as published) }. `close`: called when close is clicked.
-- `ui`: cfg.ui, for this window's scale and size (ui.queue_scale, ui.queue_w, ui.queue_h: unscaled, 0 to fit the
-- content); `save()` marks it changed. Returns an error, or nil.
local dirty = false
function M.render(mine, others, close, ui, save)
    qs = util.clamp(math.floor(tonumber(ui.queue_scale) or 100), 50, 200) / 100
    local sections = { { lines = lines_of(mine, true) } }
    local names = {}
    for name, d in pairs(others or {}) do if type(d) == 'table' then names[#names + 1] = name end end
    table.sort(names)
    for _, name in ipairs(names) do
        local d = others[name]
        d.name = d.name or name
        sections[#sections + 1] = { lines = lines_of(d, false) }
    end
    -- Its size, unscaled, set each frame (a scale change resizes it); a drag of the corner is read back and kept.
    local uw, uh = tonumber(ui.queue_w) or 0, tonumber(ui.queue_h) or 0
    uw = uw > 0 and math.max(uw, MIN_W) or W
    local w = S(uw)
    local stack = stacked(w)
    local h = HEAD + (stack and STACK or 0) + 2
    for _, sec in ipairs(sections) do
        for _, l in ipairs(sec.lines) do h = h + l.h end
        h = h + 4
    end
    h = h + PAD / 2
    uh = uh > 0 and math.max(uh, MIN_H) or h
    local wh = S(uh)
    local sw, sh = kit.screen()
    imgui.SetNextWindowPos({ 260, 260 }, ImGuiCond_FirstUseEver)
    imgui.SetNextWindowSizeConstraints({ S(MIN_W), S(MIN_H) }, { sw, sh })
    imgui.SetNextWindowSize({ w, wh }, ImGuiCond_Always)
    local vars = kit.push_style(COLOURS, ImGuiStyleVar_WindowRounding, S(10), ImGuiStyleVar_WindowPadding, { 0, 0 },
        ImGuiStyleVar_WindowBorderSize, 1)
    local ok, err, closed = true, nil, false
    if imgui.Begin('SidekickCP: Action Queue###sk_queue_window', { true }, FLAGS) then
        local nw, nh = two(imgui.GetWindowSize())
        if nw and nh and (math.abs(nw - w) > 1 or math.abs(nh - wh) > 1) then  -- dragged by its corner
            ui.queue_w, ui.queue_h = math.floor(nw / (kit.scale * qs) + 0.5), math.floor(nh / (kit.scale * qs) + 0.5)
            w, wh, dirty = nw, nh, true
        end
        if dirty and not imgui.IsMouseDown(0) then dirty = false; save() end  -- let go: saved
        ok, err = pcall(function ()
            local x0, y0 = imgui.GetCursorScreenPos()
            local dl = imgui.GetWindowDrawList()
            closed = draw(dl, x0, y0, w, sections, stacked(w))
            -- The resize triangle in the bottom-right corner, as Vanacore's windows: ImGui's grip under it does the drag.
            local gx, gy, g = x0 + w - S(3), y0 + wh - S(3), S(13)
            local hot = kit.over(gx - S(18), gy - S(18), S(24), S(24))
            kit.tri(dl, { gx, gy - g }, { gx, gy }, { gx - g, gy }, hot and P.text or P.dim, hot and 0.9 or 0.55)
        end)
    end
    imgui.End()
    kit.pop_style(COLOURS, vars)
    if rescale then
        ui.queue_scale, rescale = rescale, nil
        save()
    end
    if closed then close() end
    if not ok then return err end
end

return M
