# SidekickCP: changes from Sidekick 3.1.5

SidekickCP is a modified version of [Sidekick](https://github.com/seekey13/Sidekick) v3.1.5 by **Seekey**, released
under the same GNU GPL v3 or later. Everything below is a change from that release; everything not listed works as it
does in Sidekick.

The goal: heal the way the external tool **CurePlease** does. Fast, Curaga-first, cures before debuff removal, and
speed over MP when people are in trouble. Plus a few interface additions.

## Versions

- **3.1.5-cp4**: Doom and Curse first (§5.11); the Action Queue window gets a scale box and a resize triangle,
  tighter spacing, and narrows further, the scale box moving under the title (§5.7).
- **3.1.5-cp3**: Action Queue in Sidekick Settings' look, with a section per SidekickCP session (§5.7); BLU set read
  at load, so a reload keeps your blue magic and the Heal page (§5.9); Exuviation (§5.10).
- **3.1.5-cp2**: Learn the wait (§2.1), Hold my commands (§5.6), the Action Queue window (§5.7), saved names for
  Tracked players (§5.8).
- **3.1.5-cp1**: first release: everything else below.

### 3.1.5-cp4 in detail

**Doom and Curse first** (new option, §5.11)
- Setting `remove.doom_first`, default **off**. Standard theme: a switch at the top of the Debuff removal section
  (Remove page). Classic theme: a checkbox under Removal Targets in Debuff Removal.
- On, a new behavior (`remove_first`, `core/engine.lua`) runs right after urgent healing (the Curaga rule, Critical and
  Danger) and ahead of efficient healing. It looks at the whole party for **Doom** first, then for **Curse, Curse II or
  Bane**, and sends the first ready remover you have ticked (Cursna, Holy Water...) that reaches them.
- Before, removal ran after every cure and went member by member, so a Doomed player late in the list waited behind
  someone else's Poison. Off, that is still how it works.
- It respects everything removal already does: Removal Targets (players unticked are left alone), debuff picks (a
  curse switched off stays on, per player too), remover order, the item wait, and Divine Caress (never on the Doomed).
- It shares Debuff removal's own on/off switch: with removal off, this is off too.
- `behaviors/remove.lua` now returns `remove.all` (the usual removal) and `remove.first` (this one); the removal itself
  takes an optional set of status ids to limit what it looks for.

**Action Queue window** (§5.7)
- **Scale box**: `< 100% >` in its header, 50–200 % in 5 % steps; click the value to type one. Saved as
  `ui.queue_scale`, separate from Sidekick Settings' scale.
- **Resize triangle** in the bottom-right corner; the size is saved on release (`ui.queue_w`, `ui.queue_h`). Until
  you drag it, the window fits its content (320 wide).
- **Tighter spacing**: edge padding 16 → 10, row height 26 → 20, section header 34 → 26, title bar 44 → 34, label
  column (Now / Held / Next) 58 → 42, smaller gaps between sections; "NAME (YOU)" with one space.
- **Narrower**: drags down to 170 wide (was 300). When it's too narrow for the title, scale box and × on one line,
  the scale box moves to its own line under "Action Queue"; widen it and it moves back. The grey reason after a value
  is dropped when there's no room, and long values are cut short with "…".

**Other**
- Version `3.1.5-cp4`; README lists Doom and Curse first and the scalable Action Queue.
- Files changed: `SidekickCP.lua`, `behaviors/remove.lua`, `core/engine.lua`, `core/settings.lua`, `ui/classic.lua`,
  `ui/model.lua`, `ui/queue_window.lua`, `ui/window.lua`, `README.md`, `CHANGES.md`.

---

## 1. Name, files and folders

| | Sidekick 3.1.5 | SidekickCP |
|---|---|---|
| Addon folder / main file | `addons/sidekick/Sidekick.lua` | `addons/SidekickCP/SidekickCP.lua` |
| Load command | `/addon load sidekick` | `/addon load sidekickcp` |
| Settings, profiles, theme, session files | `config/addons/sidekick/` | `config/addons/sidekickcp/` |
| Version | `3.1.5` | `3.1.5-cp4` |
| HUD title | Sidekick | SidekickCP |

- Chat commands are unchanged (`/sk`, `/sidekick`). **Don't load Sidekick and SidekickCP together**: both answer `/sk`.
- Settings start fresh under the new folder. To keep yours, copy `config/addons/sidekick/` to
  `config/addons/sidekickcp/` before the first load.
- Every alt on the PC should run SidekickCP: sessions find each other through the `sidekickcp` folder, so a SidekickCP
  session does not see a Sidekick one.

---

## 2. Healing speed and order

### 2.1 Shorter lockout between casts (`core/can.lua`)
- `can.SPELL_THROTTLE` lowered from **3.1 s to 2.0 s**, as CurePlease releases its cast lock about 2 s after the cast
  bar fills. Sidekick sends the next spell sooner after each cast.
- **Wait after a spell** (`heal.cast_gap`, default **2000 ms**, 1000–3500) sets that wait.
- **Learn the wait** (`heal.learn_gap`, default **on**): the wait is tuned from packets (`core/engine.lua`, `tune`).
  It still starts at the spell's "finished" 0x028 packet. A spell sent right at the end of the wait that the server
  takes (its "began casting" 0x028 comes back within 1 s) shortens the wait by 0.02 s. One that doesn't lengthens it
  by 0.25 s. The wait settles just above the server's real post-spell lockout, within 1.0–3.5 s. It starts again from the
  slider value at each load or slider change. `/sk plan` prints the current wait, and the Heal page shows it.

### 2.2 All healing before debuff removal (`core/engine.lua`)
- Behavior order was: urgent healing → **debuff removal** → … → efficient healing.
- Now: urgent healing → **efficient healing** → debuff removal → wake → recover → … Every cure goes ahead of a -na
  spell, as in CurePlease.

### 2.3 Overcure (`behaviors/heal.lua`, setting `heal.overcure`, default **on**)
- Sidekick 3.1.5 held up to 15 s in the Danger band for a cure nearly off recast.
- With Overcure on, nothing waits: when the best tier is on recast, the closest tier that is ready goes, bigger
  (overcuring) or smaller. Turn it off for the original hold.

### 2.4 Efficient-band holds made optional (`heal.wait_regen`, `heal.no_overheal`, default **off**)
- **Wait for Regen**: counting a ticking Regen's HP as already healed (and waiting for it) is now an option. Off: heal
  now, as CurePlease does.
- **Never overheal**: waiting while every heal would overheal is now an option. Off: heal now.

### 2.5 Heal range (`heal.max_dist`, default **20 yalms**, 0 = no limit)
- Party members farther than this from you are never healed, never cast on, and don't count toward the Curaga rule.
  You are always included.

---

## 3. Curaga rule (CurePlease-style) (`behaviors/heal.lua`)

A new step that runs **before all other healing** (before Critical), switched by `heal.curaga_rule` (default **on**).
An area cure goes as soon as either trigger is met within one area cure's reach:

| Setting | Default | Fires when |
|---|---|---|
| **Curaga in danger** (`heal.curaga_danger`) | 2 | this many members are under their Danger line |
| **Curaga members** (`heal.curaga_count`) + **Curaga under** (`heal.curaga_under`) | 3 at 75 % | this many members are at or under the % |

- 0 turns a trigger off. The danger trigger is checked first.
- **Tier**: of the area cures that are ready now, the biggest that doesn't overheal the worst member it covers (else
  the smallest). It never waits on a recast, with or without Overcure.
- **Divine Seal first** when someone the Curaga covers is under their Critical line and Divine Seal (or another boost
  for the cure) is ready.
- **Curaga on** (`heal.curaga_target`): who it's cast on. Default **Lowest member** (the lowest on HP of those that
  triggered it), or pick a member. A picked member is used while in range and the Curaga on them covers enough of the
  others; otherwise the lowest member, then whoever's area covers the most.

---

## 4. Party and alliance defaults

- **Alliance**: in an alliance, healing and debuff removal default to **your own party only**; the other alliance
  parties start unticked (`settings.left_out`). Tick them under Heal targets / Remove to include them. Existing
  explicit choices are kept.
- **Area buffs: only check myself** (`buff.self_aoe`) now defaults to **on** (a one-time migration turns it on in older
  settings files). Off, it also checks party members within **10 yalms** (the spell's area); the tooltip says so.
- **Ignore trusts** (`buff.ignore_trusts`, default **on**): trusts are never looked at for buffs. A trust lacking a buff
  never makes it go, never holds it, and never gets one aimed at it.

---

## 5. New picks and options

### 5.1 Devotion target (WHM, Heal page)
- A **Devotion on** dropdown on the Heal page (also under Recover): Lowest MP, or a party member (those with MP listed
  first). Same setting as `/sk devotion`.

### 5.2 Wake sleepers: spell to use (`wake.spell`)
- A **Wake with** dropdown: Auto (Curaga for two or more asleep, else the cheapest), or a family (Cure, Curaga, Curing
  Waltz…), its cheapest tier that can go. Falls back to Auto while the picked family can't go.

### 5.3 Drain / Aspir: highest available
- Drain and Aspir rows have a dropdown in place of per-tier checkboxes: **Auto (highest available)** casts the highest
  tier that's ready (Aspir II on recast → Aspir), or pick one tier.

### 5.4 Drain Samba / Aspir Samba: highest available (DNC)
- The Samba row's pick adds **Drain Samba (highest available)** and **Aspir Samba (highest available)**: the highest
  tier of that Samba that can go, else its highest, waited for. Picks are stored as `best:<family>` (`settings.picks`).

### 5.5 Songs / Rolls before heals (BRD, COR) (`song.ahead`, `roll.ahead`, default **off**)
- **Songs before heals** / **Rolls before heals**: your songs or rolls (Double-Up included) go ahead of every heal,
  the Curaga rule and Critical too. Only Light Arts / Addendum: White go before them. Off: healing first, as before.

### 5.6 Hold my commands (`ui.hold_commands`, default **on**, `core/hold.lua`)
- While automation runs, your own action commands (`/ma`, `/song`, `/nin`, `/ja`, `/pet`, `/ws`, `/ra`, `/item`),
  whether typed, from a macro or sent by Multisend (`/mss`) from another client, fit into Sidekick's turns instead of
  failing while it casts:
  - Sidekick free (not casting, out of the lockout): your command goes now, and Sidekick waits its usual gap after it.
  - Sidekick casting or in the lockout: the command is held and sent the moment the cast lands, ahead of any heal,
    buff or removal. A newer command replaces a held one.
  - Dropped, with a chat line, after 10 s unsent, and a weapon skill under 1000 TP or while not engaged.
- A choice from the game's own menus (Abilities, Magic) is not a command and can't be held.
- On the UI / Log page under AUTOMATION (Classic: right-click Start/Stop).

### 5.7 Action Queue window (`ui.queue_window`, default off, `/sk queue`, `ui/queue_window.lua`)
- A small window, in either theme, drawn in Sidekick Settings' fonts, colours and section headers. One section per
  character: yours first, then each other SidekickCP session on this PC (published in its session file, `queue`
  line, about once a second; sessions on cp1 or upstream Sidekick don't publish one). Each section shows:
  - **Now**: the spell being cast (Sidekick's, with its reason, or yours), else the seconds until the next command
    can go, or Ready.
  - **Held**: your command held by Hold my commands, and the seconds before it's dropped. It goes ahead of Next.
  - **Next**: what Sidekick would send next as things stand, and why. While a spell casts, what it would pick if the
    cast landed now (shown only, never sent).
  - Yours only: the last four actions sent, with how long ago.
- Opened from the HUD ☰ menu (Windows), the Settings sidebar's TOOLS, Classic's Start/Stop right-click menu, or
  `/sk queue`.
- Its own scale, `< 100% >` in its header (50–200 %, 5 % steps, click the value to type one; `ui.queue_scale`), and a
  resize triangle in the bottom-right corner (`ui.queue_w`, `ui.queue_h`; until dragged it fits its content).
  It narrows to 170 wide; too narrow for one header line, the scale box moves under the title (cp4).

### 5.8 Tracked players: saved names (`ui.track_names`, `ui/track_saved.lua`)
- On the Tracked players page (Standard theme), **SAVED NAMES**: type a player's name and **Add**. Names are kept for
  the character until deleted, across loads.
- Each saved name has a checkbox: ticked, that player is tracked automatically whenever they're near you and not in
  your party or alliance (checked once a second, with a /check for their level as `/sk track` does); unticked, kept
  but left alone. **Delete** removes the name (and stops tracking them). Each row says tracked, out of range, not near
  you, or in your party.
- Untracking a ticked name by hand (Untrack, `/sk untrack`) unticks it, so it isn't tracked again the moment it's seen.

### 5.9 BLU set read at load (`jobs/blu.lua`)
- Sidekick 3.1.5 knows your blue magic set only from the server's 0x044 packet, sent when you zone or change a spell.
  Loaded or reloaded mid-session, it listed no set blue magic (only the Unbridled spells) until then, so a BLU had no
  Heal page even with Magic Fruit or Pollen set. SidekickCP reads the set from the client's memory at load, as the
  blusets addon does; the packet still updates it after.

### 5.10 Exuviation (BLU) (`core/knowledge.lua`)
- Added beside Sidekick 3.1.5's Pollen, Healing Breeze, Wild Carrot, Magic Fruit and Plenilune Embrace:
  **Exuviation** (on you: ~85 HP, under Heal, and one ailment Erase removes, under Remove). Shown only while learned
  and set. White Wind, Restoral and Regeneration are left out: CatsEyeXI doesn't have them.

### 5.11 Doom and Curse first (`behaviors/remove.lua`, `core/engine.lua`)
- **Doom and Curse first** (`remove.doom_first`, off by default; a switch at the top of Debuff removal, a checkbox
  under Removal Targets in Classic). On: Doom on anyone, then Curse, Curse II or Bane, is taken off ahead of
  efficient healing; only critical and danger cures go before it. Off: as 3.1.5, every cure goes first and removal
  goes member by member. Your debuff picks and Removal Targets still apply.

---

## 6. Interface (Standard theme)

- **Window scale** at the top of Sidekick Settings: `< 100% >` stepper, 5 % steps, 50–200 %; click the value to type
  one (`ui.scale`).
- **Resizable Settings window** with a resize triangle in the bottom-right corner; its size is saved
  (`ui.settings_w`, `ui.settings_h`).
- **HUD menu** (☰ on the HUD title row): jump to any Settings page, Debug mode, `/sk state`, `/sk catalog`, Party State,
  the widget, `/sk alt`, and the themes.
- **TOOLS** in the Settings sidebar (under the pages): Party State, Action Queue, Widget, Debug mode, Print state, Print catalog,
  Other sessions.
- **Party State window** (`ui/party_state.lua`, `ui.party_state`): Classic's party table for the Standard theme.
  Slot, name, job, HP, MP, TP, buffs (all on hover), distance and status for party, pet, alliance and tracked players.
- **Debug** section on the UI / Log page: Debug mode switch and a Print state button.
- **Heal page** sections: SPEED (Wait after a spell, Learn the wait), RANGE, CURAGA RULE, CURE TIERS (Overcure), EFFICIENT HEALING (Wait for Regen, Never
  overheal), POTENCY, HEAL TARGETS, DEVOTION.
- **Buff page**: Ignore trusts switch, and the 10-yalm note for Area buffs.
- **Remove page**: Doom and Curse first switch at the top of Debuff removal.
- Tooltips updated for the alliance defaults and new options.

## 7. Interface (Classic theme)

- Heal: Wait After a Spell (ms), Learn the Wait, Heal Range, Curaga Rule with Curaga in Danger / Curaga Members / Curaga (HP%) / Curaga On, Overcure, Wait for
  Regen, Never Overheal.
- Party State: Ignore Trusts checkbox; updated Area-buff tooltip.
- Debuff Removal: Doom and Curse First checkbox under Removal Targets.
- Wake: Wake With pick. Songs / Rolls: Songs / Rolls Before Heals.
- Rows with a tier dropdown (Drain, Aspir) draw it after their checkbox.

---

## 8. Internal

- `settings.left_out(set, u)`, `settings.best_family(pick)`, `settings.picks(pick, a)` added (`core/settings.lua`).
- `kit.typed()` (typed number box) and the `left` / `menu` icons added (`ui/kit.lua`).
- To stay under LuaJIT's limit of 200 locals per chunk, `ui/window.lua`'s tooltip strings live in one `TIPS` table and
  the Party State window and sidebar tools are in `ui/party_state.lua`.
- New settings, with their defaults: `heal.curaga_rule = true`, `heal.curaga_count = 3`, `heal.curaga_under = 75`,
  `heal.curaga_danger = 2`, `heal.curaga_target = ''`, `heal.max_dist = 20`, `heal.cast_gap = 2000`,
  `heal.learn_gap = true`, `heal.overcure = true`,
  `heal.wait_regen = false`, `heal.no_overheal = false`, `buff.self_aoe = true`, `buff.ignore_trusts = true`,
  `wake.spell = ''`, `remove.doom_first = false`, `song.ahead = false`, `roll.ahead = false`, `ui.party_state = false`, `ui.hold_commands = true`, `ui.queue_window = false`, `ui.queue_scale = 100`, `ui.queue_w = 0`, `ui.queue_h = 0`, `ui.track_names = {}`.

## Files changed from Sidekick 3.1.5

`SidekickCP.lua` (renamed from `Sidekick.lua`), `behaviors/buff.lua`, `behaviors/heal.lua`, `behaviors/recover.lua`,
`behaviors/remove.lua`, `behaviors/wake.lua`, `core/can.lua`, `core/engine.lua`, `core/ja.lua`, `core/settings.lua`,
`core/share.lua`, `core/themes.lua`, `jobs/brd.lua`, `jobs/cor.lua`, `ui/classic.lua`, `ui/kit.lua`, `ui/model.lua`,
`ui/window.lua`, `README.md`; new: `core/hold.lua`, `ui/party_state.lua`, `ui/queue_window.lua`, `ui/track_saved.lua`, `CHANGES.md`.

**Testing:** loaded and used in game on CatsEyeXI (WHM/DNC). Not every option has been exercised in game yet
(BRD/COR songs and rolls before heals in particular). Upstream Sidekick's automated tests (`tests/`) are not part of
this repository and were not run against these changes.
