--[[
    Your own action commands while automation runs (ui.hold_commands, SidekickCP): a /ws, /ja, /ma, /ra or /item
    typed, from a macro or sent by Multisend (/mss) from another client. One that can go now goes; Sidekick waits its
    usual gap after it. One sent while Sidekick is casting or in the lockout after an action is held and sent the
    moment it can go, ahead of anything Sidekick would do. One held past hold.WAIT seconds is dropped, as is a weapon
    skill without the TP or while not engaged. Sidekick's own commands pass: it says what it queues (hold.mine).
    A choice from the game's own menus never reaches here: it is no command.
    The Shorthand plugin re-issues each /ws, /ma, /ja as `/raw /ws "Name" <target>` (its own name and target
    spelling), so a command is known by its kind and action name (hold.key), past a leading /raw: Sidekick's own,
    and one of yours let through, pass in either form.
    Lag: a command sent (held, or let through) is watched. A weapon skill that leaves your TP at 1000 or more, or a
    spell that never shows as cast, within CONFIRM seconds didn't go off (the server turned it down, still busy on its
    side): it's held again and resent, up to RETRIES times.
]]--

local hold = {}

hold.WAIT = 10         -- seconds a held command may wait before it's dropped
local OWN_WAIT = 5     -- seconds a command Sidekick queued takes to come back through the command event
local WS_TP = 1000
local CONFIRM = 2.5    -- seconds for a command sent to show it went off
local RETRIES = 2
local ENGAGED = 1

-- The commands held, by their first word.
local VERBS = {
    ['/ws'] = 'ws', ['/weaponskill'] = 'ws',
    ['/ja'] = 'ja', ['/jobability'] = 'ja', ['/pet'] = 'ja',
    ['/ma'] = 'ma', ['/magic'] = 'ma', ['/song'] = 'ma', ['/so'] = 'ma', ['/ninjutsu'] = 'ma', ['/nin'] = 'ma',
    ['/ra'] = 'ra', ['/range'] = 'ra', ['/shoot'] = 'ra', ['/throw'] = 'ra',
    ['/item'] = 'item',
}

local own = {}   -- [hold.key] = when Sidekick queued it (or let one of yours through)
local held       -- { command, kind, at, tries }
local watch      -- the command last sent: { command, kind, at, tries }

-- `command`'s kind and its key, 'kind:action name' in lower case, past a leading /raw (Shorthand) and without its
-- target (<t>, <me>, a name or an id); nil when it's no action command.
function hold.key(command)
    local rest = tostring(command or ''):gsub('^%s*/[Rr][Aa][Ww]%s+', '')
    local verb, args = rest:match('^%s*(%S+)%s*(.-)%s*$')
    local kind = VERBS[(verb or ''):lower()]
    if not kind then return nil end
    local name = args:match('^"([^"]*)"') or args:match("^'([^']*)'")
    if not name then
        name = args:gsub('%s+<[^>]*>$', ''):gsub('%s+%d+$', '')
    end
    name = name:gsub('%s+', ' '):lower()
    return kind, kind .. ':' .. name
end

-- Sidekick is about to queue `command`, or one of yours goes through now: let it through as it comes back,
-- Shorthand's /raw form too.
function hold.mine(command, now)
    local _, key = hold.key(command)
    if key then own[key] = now end
end

-- The kind of action `command` is ('ws', 'ja', 'ma', 'ra', 'item') when it's one of yours to hold; nil for any
-- other command and for Sidekick's own.
function hold.kind(command, now)
    local kind, key = hold.key(command)
    if not kind then return nil end
    for c, t in pairs(own) do if now - t > OWN_WAIT then own[c] = nil end end
    if own[key] then return nil end
    return kind
end

-- Hold `command` (a newer one replaces it).
function hold.put(command, kind, now, tries) held = { command = command, kind = kind, at = now, tries = tries or 0 } end

-- `command` (of `kind`) was just sent, held or let through: watch that it goes off (hold.check).
function hold.sent(command, kind, now, tries)
    watch = { command = command, kind = kind, at = now, tries = tries or 0 }
end

-- A line to say when the command last sent didn't go off (it's held again, to resend) or is given up on; nil
-- while it's still watched, once it went off, or when there's nothing to tell. `g`: the snapshot.
function hold.check(g)
    local w = watch
    if not w or held then return nil end
    local spell_shown = (g.cast_at or -math.huge) >= w.at or (g.finished or -math.huge) >= w.at
    if w.kind == 'ma' and spell_shown then watch = nil; return nil end
    if g.now - w.at < CONFIRM then return nil end
    watch = nil
    local failed = (w.kind == 'ws' and (g.me.tp or 0) >= WS_TP and g.me.status == ENGAGED) or w.kind == 'ma'
    if not failed then return nil end
    if w.tries >= RETRIES then
        return ('Your command didn\'t go off after %d tries (lag?): %s'):format(w.tries + 1, w.command)
    end
    hold.put(w.command, w.kind, g.now, w.tries + 1)
    return ('Your command didn\'t go off (lag?), sending it again: %s'):format(w.command)
end

function hold.held() return held ~= nil end

-- The held command and the seconds before it's dropped, for the Action Queue window; nil when none.
function hold.peek(now)
    if held then return { command = held.command, left = hold.WAIT - (now - held.at) } end
end

function hold.clear() held, watch = nil, nil end

-- The held command to send now that the server will take one, or nil; the second result a line to say why one
-- was dropped; the third and fourth its kind and how many times it was resent. `g`: the snapshot.
function hold.take(g)
    local h = held
    if not h then return nil end
    held = nil
    if g.now - h.at > hold.WAIT then
        return nil, ('Held command dropped, not sent within %d s: %s'):format(hold.WAIT, h.command)
    end
    if h.kind == 'ws' then
        if (g.me.tp or 0) < WS_TP then
            return nil, ('Held weapon skill dropped, %d TP: %s'):format(g.me.tp or 0, h.command)
        end
        if g.me.status ~= ENGAGED then return nil, ('Held weapon skill dropped, not engaged: %s'):format(h.command) end
    end
    return h.command, nil, h.kind, h.tries
end

-- A held command past hold.WAIT is dropped even while the server won't take one: the line to say so, or nil.
function hold.expire(now)
    if held and now - held.at > hold.WAIT then
        local c = held.command
        held = nil
        return ('Held command dropped, not sent within %d s: %s'):format(hold.WAIT, c)
    end
end

return hold
