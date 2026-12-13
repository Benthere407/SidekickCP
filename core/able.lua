--[[
    Your own action commands this job can't do (ui.skip_unable, SidekickCP): a /ma, /ws or /ja sent (by Multisend
    to every client, say) that this character can't use is ignored, with a line saying so, so it's never held or
    resent. A song on White Mage, a sword weapon skill with a club equipped.
      /ma  - a spell neither your main job nor your support job has at their levels, or one you never learned.
             Trusts aren't checked; blue magic only by job (the set is the server's to check).
      /ws  - a weapon skill the client doesn't list for you now (HasWeaponSkill: your weapon and skill).
      /ja  - an ability the client doesn't list and Sidekick's catalog doesn't know for this job (pet commands,
             blood pacts and stratagems are listed only while usable, so those the catalog knows pass).
    A name the client's DATs don't know passes: only what's sure to fail is ignored. /ra and /item always pass.
]]--

local able = {}

local TRUST = 'trust'
local BLUE_MAGIC = 'blue'
local TYPES = { [8] = TRUST, [6] = BLUE_MAGIC }  -- spell Type: 6 blue magic, 8 trust (core/catalog.lua)
local WEAPON_SKILL = 3                           -- ability Type; weapon skills' ids are below WS_END
local WS_END = 512
local JOB_POINTS = 99                            -- a spell level above it is a job point gift: main job at 99

local by_name   -- { spells = { [lower name] = id }, ws = {...}, ja = {...} }, built once

local function names(res)
    if by_name then return by_name end
    by_name = { spells = {}, ws = {}, ja = {} }
    local function put(t, row, id)
        for _, n in ipairs({ row.en, row.jp }) do
            if type(n) == 'string' and n ~= '' then
                n = n:gsub('%s+', ' '):lower()
                if t[n] == nil then t[n] = id end
            end
        end
    end
    for id, s in pairs(res.spells) do put(by_name.spells, s, id) end
    for id, a in pairs(res.abilities) do
        if a.type == WEAPON_SKILL then
            if id < WS_END then put(by_name.ws, a, id) end
        else
            put(by_name.ja, a, id)
        end
    end
    return by_name
end

-- The id `name` has in `t`; a name with a target after it ("cure iii benthere") by its words before the target.
local function find(t, name)
    if t[name] then return t[name] end
    local short = name:match('^(.-)%s+%S+$')
    return short and t[short]
end

-- Whether the client lists any weapon skill for you: until it does, none is judged.
local function any_ws(p, t)
    for _, id in pairs(t.ws) do if p:HasWeaponSkill(id) then return true end end
    return false
end

-- Whether job `job` at level `lv` has spell row `s`.
local function job_has(s, job, lv)
    local need = job and job > 0 and s.lv[job]
    if not need or not lv or lv <= 0 then return false end
    if need > JOB_POINTS then return lv >= JOB_POINTS end
    return lv >= need
end

-- Why `kind`/`name` (hold.key's: name in lower case) can't be done now, or nil when it can or isn't known.
-- `res`: core/resources.load(); `cat`: Sidekick's catalog for this job (its list).
function able.why(kind, name, res, cat)
    if kind ~= 'ma' and kind ~= 'ws' and kind ~= 'ja' then return nil end
    local p = AshitaCore:GetMemoryManager():GetPlayer()
    local main, sub = p:GetMainJob(), p:GetSubJob()
    local main_lv, sub_lv = p:GetMainJobLevel(), p:GetSubJobLevel()
    if main_lv == 0 then return nil end  -- not loaded yet
    local t = names(res)
    if kind == 'ma' then
        local id = find(t.spells, name)
        local s = id and res.spells[id]
        if not s then return nil end
        local type_ = TYPES[s.type]
        if type_ == TRUST then return nil end
        if not (job_has(s, main, main_lv) or job_has(s, sub, sub_lv)) then
            return ('%s: not a spell of this job'):format(s.en)
        end
        if type_ ~= BLUE_MAGIC and not p:HasSpell(id) then return ('%s: not learned'):format(s.en) end
        return nil
    end
    if kind == 'ws' then
        local id = find(t.ws, name)
        local a = id and res.abilities[id]
        if not a then return nil end
        if not p:HasWeaponSkill(id) and any_ws(p, t) then return ('%s: not with this weapon or job'):format(a.en) end
        return nil
    end
    local id = find(t.ja, name)
    local a = id and res.abilities[id]
    if not a or p:HasAbility(id) then return nil end
    for _, c in ipairs(cat or {}) do
        if (c.kind == 'ja' or c.kind == 'pet') and c.id == id then return nil end
    end
    return ('%s: not an ability of this job'):format(a.en)
end

-- Whether to say that `key` was ignored: once a second, as Shorthand may pass the same command twice (/raw).
local said = {}
function able.fresh(key, now)
    local last = said[key]
    said[key] = now
    return not last or now - last > 1
end

return able
