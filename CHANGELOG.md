# 0.8.0-RC2

## 0.8.1-RC1 — 2026-12-26

- Repair audited Hungarian authoring text; preserve original English game names, technical tokens and user/native data.
- Verify actual locale routes in Lua 5.1 and LuaJIT; reject stale reviewed translations and invalid extraction bindings where a catalog is used.
- Native rendering and live raid/server acceptance remain separate.

- Simplify Premade to group size, one named Class/Spec list, Assemble and Stop. Remove separate current/planned lists, editable count math and the FF toggle.
- Selecting a current bot Spec immediately performs the full Talent/AI/gear rebuild. Assembly configures existing owned bots and each new recruit before reporting completion. Requires owned level80 bots and InspectData API3; human members are preserved.
- Add Class-specific coupled role choices to original character context menus through an optional secure post-hook. Keep native menus/callbacks and the full Premade route when the hook is unavailable.
- Require the native autogear reset acceptance response and a fresh verified complete equipment capture. Surface rejection/unknown command/timeout without retry; rebuilding may legitimately select identical items.
- Route the existing Spec workspace selector through the same complete operation; block standalone main-role Strategy additions that would leave Talent/gear behind.
- Preserve server authorization, optional peer ownership, settings and the native bounded-reply fixes. Native acceptance pending.

# 0.8.0-RC1

- Replace the multi-pane quota planner with direct Class/Spec/count rows and an immediately updated total. Keep edits across redraw and group-size switches; derive role totals from the chosen Specs.
- Recognize your own Class and active Talent tree through local original-WotLK APIs. Support an explicit planned override; ambiguous/zero/invalid/absent data requires a choice.
- Load the requested editable Raid10 suggestion: MM Hunter, Shadow Priest, Balance Druid, Protection/Retribution/Holy Paladin, Restoration Shaman, Demonology Warlock, Blood DK, plus your character.
- Bind the exact composition to recruitment/FastForward; edits and Talent changes stop unsent steps. Count existing members and require a planned Spec for ambiguous Class matches. Existing Talents/equipment are preserved.
- World Bots opens the native bot inventory. Reject self-directed Who/strategy whispers. Keep the optional FastForward preparation explicit; recruitment alone does not apply Specs or gear.
- Include0.7.1-RC2 discovery and bounded native reply fixes. Native retest pending.

# 0.7.1-RC2

- Avoid the observed oversized native FastForward list reply: fetch list/history one record at a time and assemble up to20 UI rows, with bounded cursors and identity/navigation/Stop guards.
- Handle native240-byte UTF-8 deferred PB/DM status and bot inventory/detail replies in either chat-event order. Only validated owned reads are suppressed; unverified held text returns to its chat owner on failure/timeout.
- Keep successful background discovery and per-record FF reads out of user result/history; record one completed logical FF page.
- Preserve server authorization, existing settings and the Spec/equipment workflow. Native retest pending; no server or client binary changes.

# 0.7.1-RC1

- Fix discovery of native fully qualified command paths (for example gm on and playerbots bot), restoring permission-gated GM, Playerbots, FastForward and Dungeon Master controls.
- Correct the previously incomplete native help fixture and cold-discovery helper; keep consistent legacy short-path replies supported.
- Hide only matched successful addon-owned PB/DM own-status JSON from normal chat, preserving capability processing, unrelated messages, errors and unverified chunks.
- Preserve server authorization, existing settings and the Spec/equipment workflow. Native retest pending.

# 0.7.0-RC1

- Add reusable Playerbots Spec and equipment page for one owned level80 group bot, including raid instances between fights.
- Verify exact native preset, actual Talent through InspectData API3 and combat AI before one destructive gear reset; inspect fresh changed equipment afterward.
- Restore Follow/Stay and observed supported encounter strategies. Stop on uncertainty/combat/identity changes without mutation retries.
- Include the 0.6.4 capability recovery prerequisite. Native acceptance pending.

## 0.6.4-RC1 - 2026-12-20

- Refresh expired native capabilities on the open/requested page with one coalesced read-only batch. Preserve its draft/focus and block actions until current permissions return.
- Retry initializing PB/DM own status at most three times within a120-second batch. Close, Stop, identity change and newer navigation detach the old intent. Failed discovery does not create an endless refresh loop.
- Distinguish initialization, expiry, explicit denial, disabled modules, unsupported responses and transport failures. Add copyable diagnostics containing only status codes and observation ages.
- Remove the retired Playerbot `stance` route; preserve old drafts as unsupported until a new action is selected. Update Follow/addclass/summon guidance and ten manuals from the reviewed native source.
- Preserve FF JSON/jobs, DM group-generation checks, existing SavedVariables and peer owners. Record current accepted server pins separately from historical catalog snapshots.
- Native client/server acceptance pending; this is a reviewable RC candidate.

## 0.6.3-RC1 - 2026-12-17

- Adapt EC navigation and topic pages to ElvUI 7; retain setting owners and operational controls.
- Reviewed core: 2026.12.17-Mortoize-RC4; capability-based fallback. Native acceptance pending.

## 0.6.0-RC2 - 2026-12-14

Adds mandatory Lua 5.1 and LuaJIT 2.1 compiler checks for installer Lua and inline XML scripts, with separate per-function constant budgets and required compiler backends. Existing gameplay behavior, data ownership and runtime compatibility contracts are preserved. This release carries the accepted compatibility task's build safeguards; no new native raid/server or quantitative performance acceptance is claimed.

# 0.6.0-RC1 — automatic access and basic PB/DM tools

- Automatically filter module tabs, pages, actions, search, favourites, native forms and shortcuts using fresh native command/access evidence. Remove the role-like GM view setting; GM mode is a separately authorised server checkbox.
- Add online/offline Bot inventory, server filters,20-row cursor pages, basic/AI detail and exactly four actions: login, logout, summon here, revive. Exclude humans, unverified/stale sessions and unsuitable contexts.
- Add compact PB/DM account status and local-realm grant/revoke. Keep effective access, local grant and deny separate; native security stays authoritative.
- Track own asynchronous operations without calling transport ACK a completed result. Verify request/actor/target/payload, require both logout save receipts, keep16 minimal own records and bound read-only monitoring. Stop/close never replays or cancels accepted server work.
- Read DM group coverage automatically and reject late group replies. Preserve native earned rewards/leave after coverage loss. Keep the Class builder when optional FF is unavailable; stop old FF intent explicitly.
- Preserve secure addon-only SELF, existing FF jobs/professions and optional native ownership adapters. Pool table rows separately to avoid repeated font-region allocation.
- Update ten manuals and release policy for numbered RC prereleases. Original-client rendering/combat/server acceptance remains pending. No server code changes.

# 0.5.0-alpha1 — R10 native feedback fixes

- Unified all-state FF server list with automatic read, full-list filters, exact request recovery and automatic pre-action Status.
- Aligned action rows, content-sized results and native errors isolated by workspace.
- Profession setup with lazy reviewed trainer recipe catalog and bounded, stoppable native command sequence; separate all-recipes/max teaching.
- Dungeon Master task workspaces, named profile selectors and random theme0; exact session administration.
- Existing addon-only SELF proof preserved; no server changes or game automation. Native acceptance remains pending.

# Changelog

## 0.4.0-alpha4

Keep named native subcommands separate from selected-Player SELF routes. Exact registered route matching prevents learn all default with an explicit character name from inheriting the parent learn SELF presentation. All permanent FF management and secure SELF features from alpha3 remain. Added a native-form regression for this boundary; native game acceptance remains pending.

## 0.4.0-alpha3

Addon-only FF management: permanent reservations, ISO UTC/null metadata, server-owned filtered/paged job list and event history, separate compact job details, native capability-gated Cancel/Retry/Restore with operation IDs and read-only timeout reconciliation. Local tracking stays separate and private metadata remains RAM-only. Added five existing FF registrations (714 total). SELF now uses the original secure hardware-click macro plus existing GUID read-back before the unchanged selected-Player command; no manual self-targeting or server patch. Previous-target restoration is a separate secure click. Updated ten manuals, provenance and source/installer tests using pinned original SecureTemplates code. Native client rendering/hardware/taint and server mutation acceptance remain pending.

## 0.4.0-alpha2

Addon-only R8: direct Apply/OK, automatic connection discovery, known/automatic Class-Spec choices, optional plan display, corrected ordered TalentSteps and account-level FF tracking. Uses existing GM commands. No new server commands, server patches or bundled C++ implementation. Reservation policy is maintained separately on the server.

## 0.3.0-alpha4

Repaired cold action readiness: an always-visible connection control, one-time user-action discovery without replaying modifications, and explicit immediate submission failures. Added accessible latest native results, full failure responses and focus-safe read feedback. Explicit Self now supports selected-handler Money, Talent and Profession commands with exact actor/target snapshots rechecked before sending. GM mode now sends native gm on/off and updates its checkmark only after server completion; unknown, denied and timed-out states do not claim success or rights. Added cold-login UI event flows covering discovery, Money, Party5/Raid10/Raid25 and FastForward Preview -> Apply. Native acceptance remains separate; reported server-side errors are not claimed solved without their actual responses.

## 0.3.0-alpha3

Fixed the original-ElvUI AceConfig group grammar error that prevented opening configuration: groups now use native InlineGroup without the unsupported dialogControl field. Gold section styling is leased only to own native widget instances and restored on shared-pool release; valid custom input focus and every operational callback remain. Added complete reviewed ElvUI Registry/Dialog tests for all own pages and ten locale rebuilds. The launcher initializes before options, recovers on the native world event if Minimap was late, and provides /mrealm minimap plus location/hidden-dock status. Dock geometry and foreign settings remain owned by the dock. The native alpha1 empty-button fix is retained.

## 0.3.0-alpha2

Fixed the native first-open error found during real-client testing of alpha1: original-WotLK Button:GetFontString() may return nil for an empty button. Buttons, selectors and picker rows now explicitly create and bind their own FontString before styling. Corrected the primitive fixture and added a regression for empty navigation buttons and reuse. The complete compact R7 interface remains available; alpha1 is superseded. Native retesting remains distinct from offline regression.

## 0.3.0-alpha1

Implemented the approved complete compact UI redesign: module tabs and local navigation, real GM-mode visibility checkbox, task-specific target contexts, bounded native dropdown popup, focus-safe data refresh, GUID-bound bot selection and local filtering, independent botbar, Party/Raid plan/member/quota/Spec pages, separate FastForward existing/new/jobs pages and preview tabs, and distinct Dungeon Master player/NPC/GM pages. Added an original full32px minimap icon with direct left-open/right-settings bindings, optional LDB handoff and Carbonite dock ownership preservation. Preserved all709 typed command routes, native owners, execution guards, recovery and private replies. Updated ten manuals and binary-asset packaging. Native rendering, combat and server/performance acceptance remain separate.

## 0.2.0-alpha1

Implemented the full reviewed native surface: 709 typed routes, categorized task search/favorites, dedicated profession ranks (88 verified spells), native privacy handling and related GM workflows. Added serial Party/Raid Class recruitment with reload recovery, template role/Spec preservation, bot observations/controls, world/account tools and explicit native invitation ownership. Added optional new-bot-only FastForward preparation, structured gear/Talent/cap previews, Dungeon Master NPC/global/GM views and the new dm gear route, Treasure and live Instance Tools menus. Added the optional InspectData API3 read-only/queue adapter with separate native GS/GLS. Reworked the window into bounded player/GM and bot subviews, resizing/reflow, history and ten current manuals. Native game/performance acceptance remains separate; known server money and legacy FF boundaries remain explicit.

## 0.1.0-alpha2

Implemented FastForward Apply and new-character reservation with an account text field and Class dropdown. Added strict bounded JSON parsing, fresh matching preview checks, before-send request-ID tracking, manual Status/Cancel, reload recovery and explicit local Forget. The server remains authoritative; changed plans are warnings after acceptance. No automatic retries or background polling. Updated all ten manuals. Complete GM/Playerbots coverage and native acceptance remain pending.

## 0.1.0-alpha1

First local implementation milestone. Added the shared transport/action/target services, reviewed GM workflows, all twelve Dungeon Master command routes, basic Playerbots lifecycle/control and role preview, read-only FastForward workflows, complete static command index, native ElvUI window and configuration help. Added portable Lua 5.1 behaviour checks and ZIP verification. Native acceptance and remaining planned workflows are pending.

## 0.6.1-RC1 development candidate

Allocation-free byte scan of ordinary JSON string bytes; identical escape/surrogate/control/limit handling and null/container identities, no transport or action change.

`python -X utf8 -B Development/test_luajit_runtime.py` checks actual runtime code against frozen previous behavior in real Lua5.1/LuaJIT, including optional module absence. `LUAJIT_KERNEL_ARCHIVE` selects actual installer bytes. Full publication CI remains required; no native WoW/FPS acceptance claimed.
