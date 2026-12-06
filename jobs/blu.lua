--[[
    Blue Mage: the set spells, and Diffusion. Blue magic is learned (HasSpell) but
    castable only while set: the server sends the set in its job packet (0x044,
    blu.extended) on login, zoning, a job change and a set change, and the
    catalog takes only the set ones (core/catalog.lua); until a packet has said,
    none, as one cast while not set is refused over and over. The Unbridled spells
    (knowledge's `unbridled`) are never set: they go through Unbridled Learning,
    which the engine fires first, as Enlightenment for an Addendum spell. Diffusion
    is a modifier: fired before a blue magic buff that goes on you alone, it spreads
    it to your party near you, as SCH's Accession does (behaviors/buff.lua), but
    only while someone but you lacks it.
]]--

local blu = {}

blu.JOB = 16
blu.MAGIC = 6           -- spell type
blu.SLOTS = 20
local SET = 0x08          -- 0x044: the set slots, a byte each
local SPELL_BASE = 0x200  -- a set slot holds spell id - 0x200; 0 for an empty slot
local SELF = 1            -- valid-target flag

local set, version = nil, 0

-- From the 0x044 packet: the 20 slots' bytes.
function blu.slots(bytes)
    set = {}
    for _, b in ipairs(bytes) do
        if b ~= 0 then set[b + SPELL_BASE] = true end
    end
    version = version + 1
end

-- 0x044, BLU's extended job data (core/packets.lua).
function blu.extended(d)
    if #d >= SET + blu.SLOTS then blu.slots({ d:byte(SET + 1, SET + blu.SLOTS) }) end
end

-- The set as the client holds it, for a load mid-session (SidekickCP): no 0x044 comes until you zone or change a
-- spell. Read as the blusets addon does: the inventory structure's BLU block (a pattern finds its offset), 20 slot
-- bytes at +0x04 for BLU main, +0xA0 for BLU sub. False when it can't be read or every slot reads empty (taken as
-- not loaded yet: the packet still decides).
local offset  -- the block's offset in the inventory structure (a uint32_t*), false when the pattern isn't found
function blu.from_memory(main)
    local ok, read = pcall(function ()
        local ffi = require('ffi')
        if offset == nil then
            local at = ashita.memory.find('FFXiMain.dll', 0, 'C1E1032BC8B0018D????????????B9????????F3A55F5E5B', 10, 0)
            offset = at ~= 0 and ffi.cast('uint32_t*', at) or false
        end
        if not offset then return false end
        local ptr = ashita.memory.read_uint32(AshitaCore:GetPointerManager():Get('inventory'))
        if ptr == 0 then return false end
        ptr = ashita.memory.read_uint32(ptr)
        if ptr == 0 then return false end
        local bytes = ashita.memory.read_array(ptr + offset[0] + (main and 0x04 or 0xA0), blu.SLOTS)
        local any = false
        for _, b in ipairs(bytes or {}) do any = any or b ~= 0 end
        if not any then return false end
        blu.slots(bytes)
        return true
    end)
    return ok and read == true
end

-- The set spells by id, nil until the server has said; and a count that changes with each.
function blu.set() return set end
function blu.version() return version end

-- What Diffusion spreads: blue magic that goes on you alone (not one already
-- an area spell, Diamondhide; the knowledge table's area 0 keeps Battery Charge in).
-- v2's list (its D button), to check in game against the server's.
function blu.diffuses(a)
    return a.kind == 'ma' and a.type == blu.MAGIC and a.targets == SELF and a.area == 0
end

-- Knowledge (core/knowledge.lua says what each field means): fired before a blue
-- magic buff on you alone, Diffusion lands it on your party near you.
blu.knowledge = {
    ['Diffusion'] = { role = 'modifier', applies = blu.diffuses, spreads = { area = 10, mp = 1, others = true }, note = 'on everyone near you' },
}

return blu
