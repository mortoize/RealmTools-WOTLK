<p align="center"><img src="docs/branding/realm-tools.svg" width="640" alt="Mortoize's Realm Tools"></p>

# Mortoize's Realm Tools

[![CI](https://github.com/mortoize/RealmTools-WOTLK/actions/workflows/ci.yml/badge.svg)](https://github.com/mortoize/RealmTools-WOTLK/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/mortoize/RealmTools-WOTLK?include_prereleases&label=release)](https://github.com/mortoize/RealmTools-WOTLK/releases)
![WotLK](https://img.shields.io/badge/WotLK-3.3.5a%20%2F%2012340-blue)
[![Manuals](https://img.shields.io/badge/manuals-10%20languages-d7b56d)](docs/README.md)
[![Issues](https://img.shields.io/github/issues/mortoize/RealmTools-WOTLK)](https://github.com/mortoize/RealmTools-WOTLK/issues)
[![Buy me a coffee](https://img.shields.io/badge/Buy%20me%20a%20coffee-support-ffdd00)](https://buymeacoffee.com/mortoize)

One modular **ElvUI addon for original WotLK 3.3.5a / build 12340**. Version **0.3.0-alpha4** implements the reviewed GM, Playerbots, FastForward, Dungeon Master, Treasure and Instance Tools surfaces. The alpha label records pending native game acceptance; it does not disable FastForward Apply or the team builder.

| Area | Available tools |
|---|---|
| GM | **709 reviewed native routes**: 665 Core + 44 module registrations, categorized search, typed forms, favorites and native help. Dedicated Item search/give/remove, Level/Talent, profession rank/current/max/recipes and guarded money workflows. |
| Playerbots | Native roster and controls, existing/world-bot observations, linked-account and random-bot administration, editable **Party 5 / Raid 10 / Raid 25** composition and serial Class recruitment. Optional FastForward prepares only newly recruited bots. |
| FastForward | Existing character name input; new-character account input and **Class dropdown**. Server role/Spec pairs, structured gear/Talent/cap preview, Apply, first-login reservation, Status, Cancel and reload recovery. |
| Dungeon Master | All **13** reviewed commands, player in/out/leave, named GM travel, gear/session inspection and global status. The live NPC menu handles player expedition creation, difficulty, statistics and actual available choices. |
| Other modules | Treasure's five real commands; live Instance Reset / VoA NPC menus with native prices and limits. Modules without a client-accessible operation get no invented API. |
| Integrations | Optional **InspectData API 3** observations and inspect-queue handoff, separate native **GearLens GS/GLS**, optional **RaidCooldowns** invitation ownership. |
| UI | Compact 900 x 560 workspace with module tabs/local navigation, GM mode checkbox, native selectors, own32px minimap launcher, optional botbar, resizeable scrolling window, profile fonts, gold sections, blue native input focus, history, private reply view and ten-language help. Operating UI: Hungarian/English; other choices retain English controls and the selected-language manual. |

Download the **installer ZIP** from [Releases](https://github.com/mortoize/RealmTools-WOTLK/releases), then place `Mortoizes_RealmTools` next to **ElvUI** in `Interface/AddOns`. The repository source ZIP is for development. Restart the client after installing new TOC files. A compatible native AzerothCore addon command channel is required; server permissions remain authoritative.

1. Left-click the minimap icon or run `/mrealm` to open the last workspace without sending requests. Right-click opens ElvUI settings; there is no launcher menu.
2. `/mrealm minimap` shows the icon. With an addon dock, look for the blue/gold wrench in its launcher tray; Settings reports the current icon location.
3. Use the always-visible **Check connection / Kapcsolat ellenőrzése** button to verify the native connection and installed modules. Opening/navigating sends nothing. A first blocked action can start read-only discovery once; invoke the action again afterwards. Denied or missing evidence stays unknown.
4. **GM mode / GM mód** sends `.gm on` / `.gm off`; the checkmark changes only after successful native completion. Until then the observed state is unknown/pending, never inferred from saved UI settings. This does not grant account permissions. `/mrealm gm` opens the GM workspace independently.
5. Pick a module and a task in its short left navigation. Target controls appear when needed; type existing names or choose Self/Selected/Name without changing the native target. For Money, Talent points and Profession/Skill actions on yourself, choose Self with no target or your own character selected. A changed target invalidates the reviewed operation.
6. Check group-bot checkboxes before Follow/Stay/Flee. `/mrealm botbar` toggles an independent compact bar using those exact recipients.
7. **Result / Eredmény** opens the latest non-private native response; a failed explicit action shows its actual server response immediately. Incoming results do not replace focused inputs or another review.
8. `/mrealm help` opens the ElvUI manual; `/mrealm history` shows the last100 action states; `/mrealm stop` stops unsent work.

Shortcuts: `/mrealm gm`, `bots`, `ff`, `dm`, `instances`, `treasure`, `modules`, `check`. Opening a page, selecting a result or preparing a composition never recruits, teaches or teleports by itself.

FastForward requires a matching preview at most **30 seconds** old and current server Spec choices. New-character reservation waits for the first matching new character's login; **you create that character**. There is no complete gear preview before binding. Apply rebuilds the plan on the server: a changed returned hash is reported after acceptance and is not an atomic precondition or rollback. Cap checks do not prove bot AI or encounter readiness.

Team building includes existing humans and bots, preserves existing builds and equipment, and waits for native group membership plus fresh roster evidence after each Class request. Six role presets and editable quotas/Specs are starting points, not universally optimal raid compositions. A known active Dungeon Master run blocks the builder even after temporary exit. Native travel, loot and session rules still apply.

After a timeout, use **Status** or team recovery; mutations are never retried automatically. Cancel needs a recently observed queued/reserved FF job. Forget removes only local tracking. At most **32** FF records are retained, without silent eviction. WoW saves these records during normal reload/logout; a crash before saving can lose recovery data. Stop cannot undo a sent command or accepted server job.

**Native boundaries:** direct money grants to other players and unsafe self-cap boundaries are blocked because of the reviewed server defect; use the money-mail form. Legacy FF `prep`/`prepfor` are disabled by the server; use preview/apply/reserve. NPC controls require the actual open conversation. Bot whisper replies lack request IDs and remain partial observations. InspectData, GearLens and RaidCooldowns keep their native responsibilities; no parallel inspect, score calculation, implicit invite takeover or foreign SavedVariables writes occur.

Sensitive fields are masked and cleared on navigation/send. Private responses are hidden until revealed, expire after 60 seconds or close, and are excluded from normal history/export. Commands and full responses stay in RAM.

[Manuals](docs/README.md) · [Implementation and acceptance](Planning/IMPLEMENTATION_STATUS.md) · [Testing](TESTING.md) · [Contributing](CONTRIBUTING.md) · [Support](SUPPORT.md)

Offline verification executes actual Lua 5.1 and reviewed ElvUI, RaidCooldowns, InspectData and Carbonite dock installer code against modelled client primitives, then repeats against the packaged addon. **Native client loading, server/RBAC outcomes, combat, font/caret and measured CPU/frame/heap/latency acceptance remain separate.** No native FPS/CPU claim is made.
