--[[
    Your own action commands while automation runs (ui.hold_commands, SidekickCP): a /ws, /ja, /ma, /ra or /item
    typed, from a macro or sent by Multisend (/mss) from another client. One that can go now goes; Sidekick waits its
    usual gap after it. One sent while Sidekick is casting or in the lockout after an action is held and sent the
    moment it can go, ahead of anything Sidekick would do. One held past hold.WAIT seconds is dropped, as is a weapon
    skill without the TP or while not engaged. Sidekick's own commands pass: it says what it queues (hold.mine).
    A choice from the game's own menus never reaches here: it is no command.
]]--

local hold = {}

hold.WAIT = 10         -- seconds a held command may wait before it's dropped
local OWN_WAIT = 5     -- seconds a command Sidekick queued takes to come back through the command event
local WS_TP = 1000
local ENGAGED = 1

-- The commands held, by their first word.
local VERBS = {
    ['/ws'] = 'ws', ['/weaponskill'] = 'ws',
    ['/ja'] = 'ja', ['/jobability'] = 'ja', ['/pet'] = 'ja',
    ['/ma'] = 'ma', ['/magic'] = 'ma', ['/song'] = 'ma', ['/so'] = 'ma', ['/ninjutsu'] = 'ma', ['/nin'] = 'ma',
    ['/ra'] = 'ra', ['/range'] = 'ra', ['/shoot'] = 'ra', ['/throw'] = 'ra',
    ['/item'] = 'item',
}

local own = {}   -- [command] = when Sidekick queued it
local held       -- { command, kind, at }

-- Sidekick is about to queue `command`: let it through when it comes back.
function hold.mine(command, now) own[command] = now end

-- The kind of action `command` is ('ws', 'ja', 'ma', 'ra', 'item') when it's one of yours to hold; nil for any
-- other command and for Sidekick's own.
function hold.kind(command, now)
    local verb = (command:match('^%s*(%S+)') or ''):lower()
    local kind = VERBS[verb]
    if not kind then return nil end
    local at = own[command]
    if at then
        own[command] = nil
        if now - at <= OWN_WAIT then return nil end
    end
    for c, t in pairs(own) do if now - t > OWN_WAIT then own[c] = nil end end
    return kind
end

-- Hold `command` (a newer one replaces it).
function hold.put(command, kind, now) held = { command = command, kind = kind, at = now } end

function hold.held() return held ~= nil end

-- The held command and the seconds before it's dropped, for the Action Queue window; nil when none.
function hold.peek(now)
    if held then return { command = held.command, left = hold.WAIT - (now - held.at) } end
end

function hold.clear() held = nil end

-- The held command to send now that the server will take one, or nil; the second result a line to say why one
-- was dropped. `g`: the snapshot.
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
    return h.command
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
