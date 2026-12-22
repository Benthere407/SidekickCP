# SidekickCP: changes from Sidekick 3.1.5

SidekickCP is a modified version of [Sidekick](https://github.com/seekey13/Sidekick) v3.1.5 by **Seekey**, released
under the same GNU GPL v3 or later. Everything below is a change from that release; everything not listed works as it
does in Sidekick.

The goal: heal the way the external tool **CurePlease** does. Fast, Curaga-first, cures before debuff removal, and
speed over MP when people are in trouble. Plus a few interface additions.

## Versions

- **3.1.5-cp9**: heals yourself again after Weakness wears off (§2.6); waking follows Heal Targets (§5.2).
- **3.1.5-cp8**: a Search settings box in Sidekick Settings' title bar: every page's matching settings in one
  list, usable there (§6).
- **3.1.5-cp7**: Hold my commands: a held command of yours is always the next action, shown in the Action Queue's
  Next slot (§5.6, §5.7); Ignore what this job can't do (§5.12).
- **3.1.5-cp6**: Hold my commands under lag and with the Shorthand plugin: `/raw` commands recognised, a spell not yet
  shown counts as busy, and a command that didn't go off is resent (§5.6).
- **3.1.5-cp5**: with the Curaga rule on, Curagas go only by the rule; one hurt member gets the best ready Cure (§3).
- **3.1.5-cp4**: Doom and Curse first (§5.11); the Action Queue window gets a scale box and a resize triangle,
  tighter spacing, and narrows further, the scale box moving under the title (§5.7).
- **3.1.5-cp3**: Action Queue in Sidekick Settings' look, with a section per SidekickCP session (§5.7); BLU set read
  at load, so a reload keeps your blue magic and the Heal page (§5.9); Exuviation (§5.10).
- **3.1.5-cp2**: Learn the wait (§2.1), Hold my commands (§5.6), the Action Queue window (§5.7), saved names for
  Tracked players (§5.8).
- **3.1.5-cp1**: first release: everything else below.

### 3.1.5-cp9 in detail

**Waking follows Heal Targets** (`behaviors/wake.lua`)
- Reported: Sidekick cast Cure to wake people who weren't selected. Waking looked at everyone it could see asleep, the
  alliance's other parties included, whatever was picked under Heal Targets.
- Now only those on under Heal Targets are woken: a member unticked there is left asleep, and so are the alliance's
  other parties unless turned on by name. An area cure aimed at a selected sleeper can still wake others near them.
- Unchanged: waking still uses the cheapest cure tier that can go, one unticked for healing included.
- Files changed: `behaviors/wake.lua`, `ui/window.lua`, `ui/classic.lua` (tooltips), `CHANGES.md`. Loaded in game; not yet confirmed there.

**Healing yourself after Weakness wears off** (`core/game.lua`)
- Reported: a WHM at 33% HP cast Haste, Auspice and Reraise III, and never a Cure on themselves.
- Cause: when Weakness wore off, the client went on giving the weakened max HP (411, with 490 HP at 34%). Sidekick
  took your own max HP from the client unchecked, so you were missing no HP and no heal had anything to restore.
- Now your max HP is checked against your HP and HP%, as everyone else's already was; while they disagree it's
  estimated from HP%.
- Files changed: `core/game.lua`, `CHANGES.md`. Tested outside the game with the numbers above; loaded in game, but not
  yet seen through a Weakness wearing off.

### 3.1.5-cp8 in detail

**Search in Sidekick Settings** (§6, Standard theme)
- A **Search settings** box in the title bar of Sidekick Settings, before the scale box (yours and other sessions'
  windows). While it has words in it, the page shows every setting on every page whose name holds them, under
  "PAGE / SECTION" headings, each still usable right there; an **X** beside the box clears it.
- What it matches: a setting's name (Overcure, Heal range), a spell or ability row's name and its tiers (cure ii finds
  the Cure row), a debuff's name (shows the debuff chips), a group heading (targets shows Heal Targets), or a page or
  section name (heal shows the whole Heal page). Folded sections are searched too. Case doesn't matter.
- Not matched: tooltip text. A section's on/off switch isn't shown in the results (it stays on its page).
- How (`ui/window.lua`): while searching, a line that doesn't match is drawn off screen (out of sight and out of the
  pointer's reach) with everything under it, until a line that matches; sections with no match take no room.
- Files changed: `ui/window.lua`, `README.md`, `CHANGES.md`. Not yet tried in game.

### 3.1.5-cp7 in detail

**Hold my commands: yours is the next action** (§5.6)
- Reported: after cp6, a command of yours still didn't always go in the very next action slot.
- Cause: while your command was held because a spell Sidekick sent hadn't shown as cast yet (cp6's lag check, up to
  3 s), Sidekick's own lockout (1.1 s) could end first, and Sidekick sent its next heal or buff ahead of yours.
- Now, while a command of yours is held, Sidekick sends nothing of its own (`SidekickCP.lua`, `tick`): yours goes the
  moment the server will take it, and Sidekick carries on after it. Sidekick still decides what it would do, for the
  Action Queue.
- Action Queue window: a held command shows in the **Next** slot (amber, with the seconds before it's dropped), and
  Sidekick's pick moves to a **Then** row under it. The separate Held row is gone (§5.7).

**Ignore what this job can't do** (§5.12)
- Reported: `/mss` sends a command to every client, and some get actions their job can't do: a song on White Mage, a
  sword weapon skill with a club equipped. Those were held, sent, turned down by the game and resent.
- New `core/able.lua`, setting `ui.skip_unable` (default **on**). A `/ma`, `/ws` or `/ja` of yours (typed, macro or
  `/mss`) that this character can't do is blocked with a chat line ("Ignored, Foe Lullaby: not a spell of this job:
  ..."), never held or resent.
- Files changed: `SidekickCP.lua`, `core/able.lua` (new), `core/settings.lua`, `ui/queue_window.lua`,
  `ui/window.lua`, `ui/classic.lua`, `README.md`, `CHANGES.md`.
- Not yet tried in game.

### 3.1.5-cp6 in detail

**Hold my commands: lag and Shorthand** (§5.6)
- Reported: a weapon skill sent to Donethat by `/mss` worked most of the time but sometimes never went off.
- **Shorthand plugin**: Shorthand re-issues `/ws Name <t>` (and `/ma`, `/ja`) as `/raw /ws "Name" <target>`. When
  that form reached SidekickCP first, its first word was `/raw`, so it wasn't recognised and wasn't held. Now
  `hold.key` (`core/hold.lua`) reads a command past a leading `/raw` and knows it by kind and action name, without its
  target. Sidekick's own commands, and one of yours already let through, are remembered by that key for 5 s, so
  Shorthand's rewritten copy passes instead of being held a second time.
- **Lag after Sidekick sends a spell**: SidekickCP used to treat the server as free 1.1 s after sending. With lag the
  "began casting" packet can come later, so your command went in while the server was still casting and was turned
  down. New `busy()` (`SidekickCP.lua`): a spell Sidekick sent that hasn't shown as cast or finished yet counts as busy
  for up to 3 s, and your command is held instead. `engine.sent` now records whether the last action was a spell
  (`mem.sent_spell`).
- **Did it go off?** Each command sent for you (held, or let straight through) is checked 2.5 s later
  (`hold.sent`, `hold.check`):
  - weapon skill: didn't go off if you're still engaged with 1000+ TP;
  - spell: didn't go off if it never showed as cast;
  - job abilities, ranged attacks and items aren't checked.
  One that didn't go off is held again and sent as soon as it can go, up to 2 more times. Chat says "Your command
  didn't go off (lag?), sending it again: ...", or that it gave up after 3 tries.
- A spell turned down for another reason (no MP, out of range) is also retried twice before it's given up on.
- Files changed: `SidekickCP.lua`, `core/engine.lua`, `core/hold.lua`, `CHANGES.md`.
- Not yet tried in game.

### 3.1.5-cp5 in detail

**Curagas only by the Curaga rule** (§3)
- Seen in game: Benthere alone was hurt and under Danger, Cure IV was on recast, and Donethat cast Curaga III on
  itself, which reached Benthere. Everyone else was full ("recovers 0 HP"). Danger healing picks the ready heal that
  restores the most HP per second for the hurt member, and a Curaga cast near them counted, so Curaga III beat Cure III.
- Now, while the Curaga rule (`heal.curaga_rule`) is on, Critical, Danger and efficient healing leave Curagas out
  (`behaviors/heal.lua`, `want`). One hurt member gets the best single-target Cure that's ready (Cure IV on recast:
  Cure III). With Overcure off, they don't hold for a Curaga nearly off recast either.
- Curagas still go when the rule fires (Curaga in danger, or Curaga members at or under Curaga under).
- Unchanged: with the rule off, a Curaga can go for one member, as in Sidekick 3.1.5. Waking two or more sleepers
  still uses a Curaga. Area waltzes and blue magic area heals are not affected.
- If every single-target Cure is unticked, a lone hurt member gets no heal while the rule is on.
- Curaga rule tooltips updated in both themes; README notes it.
- Files changed: `SidekickCP.lua`, `behaviors/heal.lua`, `ui/classic.lua`, `ui/window.lua`, `README.md`, `CHANGES.md`.
- Not yet tried in game.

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
- Not yet tried in game: Doom and Curse first, and the narrow Action Queue layout.

### 3.1.5-cp3 in detail

**Action Queue window, restyled and split** (§5.7)
- Drawn in Sidekick Settings' fonts, colours and teal section headers instead of plain ImGui text.
- One section per character: yours on top, labelled "(you)", then one for each other SidekickCP session on this PC.
  The other sessions publish theirs in their session file (a new `queue` line, about once a second), so their
  sections can lag up to a second. Sessions on cp1, cp2 or upstream Sidekick publish none and aren't shown.
- The last four actions sent are shown in your section only.

**BLU set read at load** (§5.9)
- New `blu.from_memory()` (`jobs/blu.lua`) reads the 20 set-spell slots from the client's memory, as the blusets
  addon does (main job or sub job BLU). Used when the catalog is built and the server hasn't sent the set yet.
- Fixes: after `/addon reload`, a BLU had only the Unbridled spells and no Heal page, and chat said "No blue magic
  until the server sends your set spells", until you zoned or changed a spell.
- If the memory can't be read (pattern not found, empty set), it falls back to waiting for the packet as before.

**Exuviation** (§5.10)
- Added to `core/knowledge.lua`: a self heal (~85 HP) under Heal and one Erase-able ailment under Remove.
- White Wind, Restoral and Regeneration were tried and taken back out: CatsEyeXI doesn't have them.

**Documentation**
- Curaga rule tier wording corrected (§3): it uses only Curagas that are ready and never waits on a recast, with or
  without Overcure.

**Files changed:** `SidekickCP.lua`, `core/knowledge.lua`, `jobs/blu.lua`, `ui/queue_window.lua`, `README.md`,
`CHANGES.md`.

### 3.1.5-cp2 in detail

**Learn the wait** (§2.1)
- New **Wait after a spell** slider (`heal.cast_gap`, 1000–3500 ms, default 2000) under SPEED on the Heal page
  (Classic: Wait After a Spell (ms)). Sidekick 3.1.5 was fixed at 3100.
- New **Learn the wait** switch (`heal.learn_gap`, default on). A spell sent within 0.35 s of the end of the wait
  tests it: if the server takes it (its "began casting" packet comes back within 1 s) the wait drops 0.02 s; if not,
  it grows 0.25 s. It stays within 1.0–3.5 s and restarts from the slider at each load or slider change.
- The Heal page shows "Wait now: N ms"; `/sk plan` prints the current wait.

**Hold my commands** (§5.6)
- New `core/hold.lua`. Commands held: `/ws` `/weaponskill`, `/ja` `/jobability` `/pet`, `/ma` `/magic` `/song` `/so`
  `/ninjutsu` `/nin`, `/ra` `/range` `/shoot` `/throw`, `/item`.
- Sidekick's own commands pass straight through: it notes each command it queues and lets it by when it comes back.
- Chat says "Holding until the cast lands: ..." when one is held, and why when one is dropped (not sent within 10 s,
  a weapon skill under 1000 TP, or not engaged).
- Only while automation is running; stopped, your commands go straight to the game.
- Switch: UI / Log page under AUTOMATION; Classic: right-click Start/Stop.

**Action Queue window** (§5.7)
- New `ui/queue_window.lua` and `/sk queue` (added to `/sk help`). Now, Held, Next and the last actions sent.
- While a spell casts, Next is what Sidekick would pick if the cast landed now. That preview never sends anything and
  never sends a "gather" party message.
- If the window ever errors it closes itself with a chat line, and `/sk queue` opens it again.
- Opened from the HUD ☰ menu, Settings TOOLS, Classic's Start/Stop right-click menu, or `/sk queue`.

**Tracked players: saved names** (§5.8)
- New `ui/track_saved.lua`: SAVED NAMES on the Tracked players page. A name must be 3–15 letters; it's saved with a
  capital first letter.
- Ticked names are tracked automatically once a second when the player is near you, unless already tracked or in
  your party or alliance.
- Untrack by hand (button or `/sk untrack`) unticks the name, so it isn't picked up again right away.

**Files changed:** `SidekickCP.lua`, `core/can.lua`, `core/engine.lua`, `core/hold.lua` (new), `core/settings.lua`,
`core/share.lua`, `ui/classic.lua`, `ui/model.lua`, `ui/party_state.lua`, `ui/queue_window.lua` (new),
`ui/track_saved.lua` (new), `ui/window.lua`, `README.md`, `CHANGES.md`.

---

## 1. Name, files and folders

| | Sidekick 3.1.5 | SidekickCP |
|---|---|---|
| Addon folder / main file | `addons/sidekick/Sidekick.lua` | `addons/SidekickCP/SidekickCP.lua` |
| Load command | `/addon load sidekick` | `/addon load sidekickcp` |
| Settings, profiles, theme, session files | `config/addons/sidekick/` | `config/addons/sidekickcp/` |
| Version | `3.1.5` | `3.1.5-cp9` |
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

### 2.6 Your own max HP is checked (`core/game.lua`) (cp9)
- Was: taken from the client as it stands, which can stay at the weakened max after Weakness wears off, so you were
  missing no HP and never got healed.
- Now: checked against your HP and HP%, as everyone else's is, and estimated from HP% while they disagree.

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
- **Curagas only by the rule** (cp5): while the rule is on, Critical, Danger and efficient healing
  never pick a Curaga, so one hurt member gets the best ready Cure (Cure IV on recast: Cure III), not a Curaga cast
  near them. Turn the rule off for Sidekick 3.1.5's behavior, where a Curaga can go for one member.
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
- Only those on under **Heal Targets** are woken; the alliance's other parties only when turned on by name (cp9).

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
- Lag and Shorthand (cp6):
  - The Shorthand plugin re-issues `/ws Name <t>` as `/raw /ws "Name" …`. Commands are now recognised past a leading
    `/raw`, and Sidekick's own (or one of yours already let through) are matched by kind and action name, so the
    rewritten form is neither missed nor held twice.
  - A spell Sidekick sent that hasn't shown as cast yet (up to 3 s) counts as busy: your command is held instead of
    going in while the server is still casting.
  - Each command sent is checked 2.5 s later: a weapon skill that left you engaged with 1000+ TP, or a spell that
    never showed as cast, didn't go off. It's resent (held, then sent as soon as it can go), up to 2 more times,
    with a chat line each time.
- Yours goes next (cp7): while a command of yours is held, Sidekick sends nothing of its own, so it can't slip
  a heal or buff in ahead of yours.
- On the UI / Log page under AUTOMATION (Classic: right-click Start/Stop).

### 5.7 Action Queue window (`ui.queue_window`, default off, `/sk queue`, `ui/queue_window.lua`)
- A small window, in either theme, drawn in Sidekick Settings' fonts, colours and section headers. One section per
  character: yours first, then each other SidekickCP session on this PC (published in its session file, `queue`
  line, about once a second; sessions on cp1 or upstream Sidekick don't publish one). Each section shows:
  - **Now**: the spell being cast (Sidekick's, with its reason, or yours), else the seconds until the next command
    can go, or Ready.
  - **Next**: your command held by Hold my commands (amber, with the seconds before it's dropped), since it goes next.
    Otherwise what Sidekick would send next as things stand, and why. While a spell casts, what it would pick if the
    cast landed now (shown only, never sent).
  - **Then**: with a command of yours held, what Sidekick would send after it. (cp2 to cp6 showed a separate Held
    row instead; cp7.)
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

### 5.12 Ignore what this job can't do (`ui.skip_unable`, default **on**, `core/able.lua`) (cp7)
- A `/ma`, `/ws` or `/ja` of yours (typed, macro, or `/mss` to every client) that this character can't do is ignored
  with a chat line, whether automation runs or not, and is never held or resent:
  - `/ma`: neither your main nor your support job has the spell at their levels (a song on WHM), or you never
    learned it. Trusts aren't checked; blue magic only by job.
  - `/ws`: the client doesn't list the weapon skill for you now (your weapon and skill), e.g. a sword weapon skill
    with a club.
  - `/ja`: the client doesn't list the ability and Sidekick's catalog doesn't know it for this job (pet commands,
    blood pacts and stratagems the catalog knows pass, as the client lists those only while usable).
- Only what's sure to fail is ignored: a name the client's data doesn't know, and `/ra` and `/item`, always pass.
- On the UI / Log page under AUTOMATION, after Hold my commands (Classic: right-click Start/Stop).

---

## 6. Interface (Standard theme)

- **Search settings** box in Sidekick Settings' title bar: every page's matching settings in one list (cp8).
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
- **UI / Log page**: Hold my commands and Ignore what this job can't do switches under AUTOMATION.
- **Tracked players page**: SAVED NAMES (name box, Add, a checkbox and Delete per name).
- **HUD ☰ menu**: an Action Queue item.
- Tooltips updated for the alliance defaults and new options.

## 7. Interface (Classic theme)

- Heal: Wait After a Spell (ms), Learn the Wait, Heal Range, Curaga Rule with Curaga in Danger / Curaga Members / Curaga (HP%) / Curaga On, Overcure, Wait for
  Regen, Never Overheal.
- Party State: Ignore Trusts checkbox; updated Area-buff tooltip.
- Debuff Removal: Doom and Curse First checkbox under Removal Targets.
- Start/Stop right-click menu: Action Queue window, Hold my commands and Ignore what this job can't do checks.
- Wake: Wake With pick. Songs / Rolls: Songs / Rolls Before Heals.
- Rows with a tier dropdown (Drain, Aspir) draw it after their checkbox.

---

## 8. Internal

- `settings.left_out(set, u)`, `settings.best_family(pick)`, `settings.picks(pick, a)` added (`core/settings.lua`).
- `kit.typed()` (typed number box) and the `left` / `menu` icons added (`ui/kit.lua`).
- To stay under LuaJIT's limit of 200 locals per chunk, `ui/window.lua`'s tooltip strings live in one `TIPS` table and
  the Party State window and sidebar tools are in `ui/party_state.lua`.
- `core/hold.lua` (held commands), `core/able.lua` (commands this job can't do), `ui/queue_window.lua` (Action Queue), `ui/track_saved.lua` (saved names) are new
  modules, kept apart from `SidekickCP.lua` and `ui/window.lua` for the same 200-locals limit.
- `engine.ready(g, mem, cfg)` takes `cfg` (to learn the wait); `engine.wait_left(g, mem)` gives the seconds until a
  command can go. `behaviors/remove.lua` returns `remove.all` and `remove.first`.
- Session files carry a `queue` line (`core/share.lua`) with that session's Action Queue; older sessions ignore it.
- `blu.from_memory(main)` (`jobs/blu.lua`) reads the set blue magic from client memory.
- New settings, with their defaults: `heal.curaga_rule = true`, `heal.curaga_count = 3`, `heal.curaga_under = 75`,
  `heal.curaga_danger = 2`, `heal.curaga_target = ''`, `heal.max_dist = 20`, `heal.cast_gap = 2000`,
  `heal.learn_gap = true`, `heal.overcure = true`,
  `heal.wait_regen = false`, `heal.no_overheal = false`, `buff.self_aoe = true`, `buff.ignore_trusts = true`,
  `wake.spell = ''`, `remove.doom_first = false`, `song.ahead = false`, `roll.ahead = false`, `ui.party_state = false`, `ui.hold_commands = true`, `ui.skip_unable = true`, `ui.queue_window = false`, `ui.queue_scale = 100`, `ui.queue_w = 0`, `ui.queue_h = 0`, `ui.track_names = {}`.

## Files changed from Sidekick 3.1.5

`SidekickCP.lua` (renamed from `Sidekick.lua`), `behaviors/buff.lua`, `behaviors/heal.lua`, `behaviors/recover.lua`,
`behaviors/remove.lua`, `behaviors/wake.lua`, `core/can.lua`, `core/engine.lua`, `core/game.lua`, `core/ja.lua`, `core/settings.lua`,
`core/knowledge.lua`, `core/share.lua`, `core/themes.lua`, `jobs/blu.lua`, `jobs/brd.lua`, `jobs/cor.lua`, `ui/classic.lua`, `ui/kit.lua`, `ui/model.lua`,
`ui/window.lua`, `README.md`; new: `core/able.lua`, `core/hold.lua`, `ui/party_state.lua`, `ui/queue_window.lua`, `ui/track_saved.lua`, `CHANGES.md`.

**Testing:** loaded and used in game on CatsEyeXI (WHM/DNC). Not every option has been exercised in game yet
(BRD/COR songs and rolls before heals in particular, and cp4's Doom and Curse first). Upstream Sidekick's automated tests (`tests/`) are not part of
this repository and were not run against these changes.
