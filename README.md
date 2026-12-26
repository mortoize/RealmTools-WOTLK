> Current release candidate: `0.8.1-RC1`. Hungarian localization repaired and checked in Lua 5.1 and LuaJIT. Native rendering and live raid/server acceptance remain separate.

> Release `0.8.0-RC2`:  one Premade bot list; actual bot Spec selection automatically changes Talent, AI and gear together. New recruits receive full role setup before completion. Native character-menu shortcuts use the same flow. Gear reset requires native acceptance and fresh equipment verification. Native retest pending.

> Playerbots / **Spec and equipment**: repeatable level80 PvE Spec + AI + gear rebuild for an owned group bot, including between raid bosses. Requires InspectData API3 for fresh Talent/equipment verification. Reset destroys worn gear; server limits apply. See [the workflow and limits](Planning/BOT_SPEC_GEAR_HU.md). Native acceptance pending.

> Historical release `0.7.0-RC1` includes the accepted Spec/AI/equipment workflow and server capability recovery. Expired permissions and initializing PB/DM tools recover without losing the open form; the retired Playerbot `stance` command is removed. Native client/server acceptance remains separate. See [capability recovery](Planning/SERVER_CAPABILITY_RECOVERY_HU.md) and [the Spec workflow](Planning/BOT_SPEC_GEAR_HU.md).

<p align="center"><img src="docs/branding/realm-tools.svg" width="640" alt="Mortoize's Realm Tools"></p>

The earlier JSON byte-scan and ElvUI7 compatibility changes are included. Required and optional addon owners remain documented in [compatibility](COMPATIBILITY.md).

# Mortoize's Realm Tools

[![CI](https://github.com/mortoize/RealmTools-WOTLK/actions/workflows/ci.yml/badge.svg)](https://github.com/mortoize/RealmTools-WOTLK/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/mortoize/RealmTools-WOTLK?include_prereleases&label=release)](https://github.com/mortoize/RealmTools-WOTLK/releases)
![WotLK](https://img.shields.io/badge/WotLK-3.3.5a%20%2F%2012340-blue)
[![Manuals](https://img.shields.io/badge/manuals-10%20languages-d7b56d)](docs/README.md)
[![Issues](https://img.shields.io/github/issues/mortoize/RealmTools-WOTLK)](https://github.com/mortoize/RealmTools-WOTLK/issues)
[![Buy me a coffee](https://img.shields.io/badge/Buy%20me%20a%20coffee-support-ffdd00)](https://buymeacoffee.com/mortoize)

One modular **ElvUI addon for original WotLK 3.3.5a / build 12340**. Version **0.7.0-RC1** automatically shows tools supported by the installed modules and your server permissions. There is no role selector. Native game acceptance is still pending; the RC label does not disable Apply or the team builder.

Includes an online/offline **Bot inventory**, four basic bot administration actions (login, logout, summon here, revive), and compact **PB/DM account access** management. Existing team controls remain separate from server-wide bot administration. See [the implemented behavior and native limits](Planning/R11_R12_IMPLEMENTATION_HU.md).

| Area | Available tools |
|---|---|
| GM | **714 reviewed native routes**: 665 Core + 49 module registrations, categorized search, typed forms, favorites and native help. Dedicated Item search/give/remove, Level/Talent, profession rank/current/max/recipes and guarded money workflows. |
| Playerbots | Native roster and controls, existing/world-bot observations, linked-account and random-bot administration, editable **Party 5 / Raid 10 / Raid 25** composition and serial Class recruitment. Optional FastForward prepares only newly recruited bots. |
| FastForward | Existing character name input; new-character account input and **Class dropdown**. Local/automatic Class-Spec choices, direct Apply/Prepare, optional gear/Talent/cap plan, permanent first-login reservations, filtered/paged server jobs, Status/event history, native Cancel/Retry/Restore and private local tracking. |
| Dungeon Master | All **13** reviewed commands, player in/out/leave, named GM travel, gear/session inspection and global status. The live NPC menu handles player expedition creation, difficulty, statistics and actual available choices. |
| Other modules | Treasure's five real commands; live Instance Reset / VoA NPC menus with native prices and limits. Modules without a client-accessible operation get no invented API. |
| Integrations | Optional **InspectData API 3** observations and inspect-queue handoff, separate native **GearLens GS/GLS**, optional **RaidCooldowns** invitation ownership. |
| UI | Compact 900 x 560 workspace with module tabs/local navigation, GM mode checkbox, native selectors, own32px minimap launcher, optional botbar, resizeable scrolling window, profile fonts, gold sections, blue native input focus, history, private reply view and ten-language help. Operating UI: Hungarian/English; other choices retain English controls and the selected-language manual. |

Download the **installer ZIP** from [Releases](https://github.com/mortoize/RealmTools-WOTLK/releases), then place `Mortoizes_RealmTools` next to **ElvUI** in `Interface/AddOns`. The repository source ZIP is for development. Restart the client after installing new TOC files. A compatible native AzerothCore addon command channel is required; server permissions remain authoritative.

1. Left-click the minimap icon or run `/mrealm` to open the last workspace. Preparation jobs may refresh its read-only list. Right-click opens ElvUI settings; there is no launcher menu.
2. `/mrealm minimap` shows the icon. With an addon dock, look for the blue/gold wrench in its launcher tray; Settings reports the current icon location.
3. Login automatically checks the native connection, modules, own access and visible native commands. Unknown/denied operational panels disappear, including their search/favorite/shortcut entries. Expired permission is renewed with read-only requests for the original unchanged intent. The GM checkbox appears only with its command permission, and GM mode off preserves your granted tools. Settings and Help remain available. Native command branches expand lazily while the catalog is open; bot/job lists read on opening.
4. **GM mode / GM mód** sends `.gm on` / `.gm off`; the checkmark changes only after successful native completion. Until then the observed state is unknown/pending, never inferred from saved UI settings. This does not grant account permissions. `/mrealm gm` opens the GM workspace independently.
5. Pick a module and task. Existing names are typed. The addon uses existing native GM commands and their target rules; no server extension is required. Apply/OK executes without a second review; destructive typed-confirmation fields remain.
6. Check group-bot checkboxes before Follow/Stay/Flee. `/mrealm botbar` toggles an independent compact bar using those exact recipients.
7. **Result / Eredmény** opens the latest non-private native response; a failed explicit action shows its actual server response immediately. Incoming results do not replace focused inputs or another review.
8. `/mrealm help` opens the ElvUI manual; `/mrealm history` shows the last100 action states; `/mrealm stop` stops unsent work.

Shortcuts: `/mrealm gm`, `bots`, `ff`, `dm`, `instances`, `treasure`, `modules`, `check`. Opening a page, selecting a result or preparing a composition never recruits, teaches or teleports by itself.

FastForward uses the known Class/Spec catalog; typed existing names resolve automatically after a short pause. Spec determines role. **Apply/Prepare executes once**, without Read Specs or mandatory Preview. View plan is optional. A new-character reservation waits for the first matching new character login; **you create that character**. Reservations do not expire. Waiting/completed/failed state remains visible across character changes. Old expired jobs require explicit native Restore when permitted. Apply rebuilds the native plan. Optional bot preparation retains internal single-use preview/GUID checks. Cap checks do not prove bot AI or encounter readiness.

Team building includes existing humans and bots, preserves existing builds and equipment, and waits for native group membership plus fresh roster evidence after each Class request. Six role presets and editable quotas/Specs are starting points, not universally optimal raid compositions. A known active Dungeon Master run blocks the builder even after temporary exit. Native travel, loot and session rules still apply.

FF follows accepted jobs with bounded read-only Status calls (at most5 per job/30 seconds); startup resumes at most4 recent jobs. Reservations stop polling after one observation. Timeout never retries a mutation. Preparation jobs automatically reads all states on opening (30-second freshness, no polling), provides server-wide account/character/Class/state/origin filters,20 jobs per page, a detail view and paged native history. Cancel/Retry/Restore automatically refresh stale Status, then send one exact-job operation ID when the native flags allow it. Timeout permits a Status read only. Forget removes local tracking only. At most **32 account-level** FF records are retained without eviction. Legacy character journals migrate conservatively. WoW saves on normal reload/logout; a crash may lose unsaved data. Stop cannot undo an accepted server job.

Bot inventory uses server filters and20-row cursor pages (60s native snapshot, at most3 cached pages in RAM). Basic/AI detail never grants control of a human or unverified session. Non-random login uses the current character as master; random login can be autonomous. Summon/revive require an online open-world bot. A queued receipt is not completion; logout needs both character and AI save receipts. The separate own operation journal retains at most16 minimal records, without account names or raw replies. Monitoring performs at most7 reads through125 seconds; Stop/close detaches it. No accepted operation is replayed. PB/DM access shows effective access, local realm grant and local deny separately; revoke removes only the local grant. The native server decides operator/target security.

Dungeon Master queries own access and group coverage. A connected eligible human group member can supply guest coverage; loss of that coverage blocks new entry/floors while native earned rewards and leaving remain intact. Global counts are not a personal-run DTO or a complete session list.

**Native boundaries:** direct money grants to other players and unsafe self-cap boundaries are blocked because of the reviewed server defect; use the money-mail form. Legacy FF `prep`/`prepfor` are disabled by the server; use preview/apply/reserve. NPC controls require the actual open conversation. Bot whisper replies lack request IDs and remain partial observations. InspectData, GearLens and RaidCooldowns keep their native responsibilities; no parallel inspect, score calculation, implicit invite takeover or foreign SavedVariables writes occur.

Sensitive fields are masked and cleared on navigation/send. Private responses are hidden until revealed, expire after 60 seconds or close, and are excluded from normal history/export. Commands and full responses stay in RAM.

[Manuals](docs/README.md) · [Implementation and acceptance](Planning/IMPLEMENTATION_STATUS.md) · [Testing](TESTING.md) · [Contributing](CONTRIBUTING.md) · [Support](SUPPORT.md)

Offline verification executes actual Lua 5.1 and reviewed ElvUI, RaidCooldowns, InspectData and Carbonite dock installer code against modelled client primitives, then repeats against the packaged addon. **Native client loading, server/RBAC outcomes, combat, font/caret and measured CPU/frame/heap/latency acceptance remain separate.** No native FPS/CPU claim is made.

SELF uses an original secure action button to select your character, then the existing read-only `guid` command verifies the server target before sending the unchanged command once. Keep your target during execution; **Previous target** restores it with a separate click. This covers reviewed selected-Player daily and native forms, including Money, Skill/Profession and Talent. Named routes stay direct. No `.gm self`, server extension or server modification is required. SELF actions and protected UI rebuilds wait until outside combat. See [R9 design](Planning/R9_FF_MANAGEMENT_SELF_HU.md).

R10 adds content-sized result dialogs, context-scoped native errors, aligned FF action rows, and separate Dungeon Master Expedition/Roguelike/Current run/NPC/Admin workspaces. The reviewed non-live profile has6 named difficulty bands and9 themes plus random0; custom IDs remain available. Native global counts never become a fabricated session roster.

Profession setup combines rank/current/max Skill with default-on trainer recipes from a selected reviewed profile. The1477 acquisition records load lazily with at most2 skill groups cached. Serial existing learn/setskill commands stop on failure/timeout/Stop/target/input/navigation/combat/close. Unknown prerequisites are skipped; another player’s Spellbook is unavailable. This is GM catalog teaching, not trainer purchases. Native all-recipes/max teaching remains separate. See [R10 design](Planning/R10_NATIVE_FEEDBACK_REDESIGN_HU.md).

ElvUI7 candidate compatibility: [required versions and upgrade guidance](COMPATIBILITY.md). Native acceptance pending.
