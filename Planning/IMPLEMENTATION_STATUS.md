> 0.8.1-RC1: Hungarian Item action terminology reviewed; locale-selection and user/native identity regressions added. No server/API/AI/gear behavior changes; native retest remains separate.

> Current version **0.8.0-RC2**. The user accepted all accumulated RealmTools changes and requested own-main merge and an RC release. Scope includes native full-path discovery, bounded FF/deferred replies, simplified Premade/own Talent recognition, and mandatory coupled bot Talent/AI/gear assignment with native context-menu access. Numbered RC/prerelease status remains; detailed native client/server/raid acceptance is separate. Earlier candidate/pending-merge statements below are historical. See COUPLED_BOT_ROLES_HU.md.

> Current candidate0.8.0-RC2 implements the user requirement that actual bot role assignment always includes Talent/AI/gear. Premade is one list; existing bot Spec selection runs immediately, assembly prepares all owned/new bots, original character menus reuse the same flow. Gear acknowledgement and fresh native capture required. Earlier RC1 plan-only/FF-checkbox statements are historical. See COUPLED_BOT_ROLES_HU.md.

> Current candidate0.8.0-RC1: simple exact Class/Spec/count team planner and own active Talent recognition; requested editable nine-bot Raid10 suggestion. World Bots opens native inventory; self bot queries rejected. Prerequisite0.7.1-RC2 fixes merged into the feature branch only. User acceptance/main merge/new Release pending. See SIMPLE_TEAM_PLANNER_HU.md.

> Current candidate0.7.1-RC2 addresses the native crash trace while ChatFrame processed an approximately15.7KB FF list packet. Native one-record list/history reads retain20-row UI pages. Chunked owned JSON is validated before suppression, with failure replay and quiet background results. Source/ZIP and native retest evidence are separate; see NATIVE_REPLY_FIX_HU.md.

> 0.7.1-RC1 fixes native full-path help discovery and matched own-status chat output after a user-reported0.7.0 regression. Candidate awaiting native retest; earlier acceptance/release statements below describe0.7.0.

> Current release: **0.7.0-RC1**. The user accepted the installed Spec/AI/gear workflow and explicitly requested own-main integration and an RC release. It includes the capability recovery prerequisite. Offline source/installer and exact-commit CI evidence accompanies the release; detailed native client/server/ICC acceptance remains separate. See [Spec and equipment](BOT_SPEC_GEAR_HU.md) and [capability recovery](SERVER_CAPABILITY_RECOVERY_HU.md). Earlier candidate and ElvUI7/RC notes below are historical.

# Implementation and acceptance: 0.6.0-RC1

R7 UI implementation, 2026-12-12: replaced the rejected oversized layout with the approved compact workspace across all modules. Native GM-mode checkbox, module/local navigation, contextual target row, custom native selectors, focus-safe asynchronous refresh, GUID-bound bot selection, team pages, FastForward pages/detail tabs, DM pages, own32px launcher and optional independent botbar are implemented. The current checkbox sends native `gm on/off`, confirms the checkmark only after handler completion, and does not create account permissions. `/mrealm gm` independently opens GM tools. Source/installer tests are distinct from native rendering/caret/combat/server/performance acceptance. See [the approved design](UI_REDESIGN_R7_HU.md).

R8 implements direct Apply/OK, automatic login connection/module discovery and GM mode without a manual check. Class/Spec choices are local or automatically resolved; Preview is optional. Native ordered TalentSteps, business envelopes, reservation metadata and bounded account-level tracking fix FF acceptance/recovery. Exact source/installer and native unit evidence is recorded separately from pending game acceptance. See R8_ACTION_WORKFLOWS_HU.md.

The reviewed client-accessible surfaces are implemented. The alpha label records **pending native acceptance**, not an implementation switch disabling Apply or recruitment. The historical R6 inventory contained 708 routes; the fresh source audit adds `dm gear`, for **714** current routes (665 Core +49 module routes, using existing native commands). The 229 planned native scenarios are not retrospectively marked passed by offline tests.

| Contract | Implementation |
|---|---|
| Modular addon | One root/TOC, common transport, action, identity, validation, UI and help services. |
| Native transport | One active operation, bounded queue/response/counters, strict sender/channel/identity matching, no mutation retry, unsent Stop. |
| Full GM surface | 665 Core + 49 module registrations; typed forms or specialized routes for every entry, categorized task search/favorites/native help. Legacy parsers have reviewed subforms. |
| Daily GM tools | Explicit Item lookup/ID/link/give/remove, Level/Talent, 88 profession rank spells, combined setup with lazy trainer recipes and separate native all-recipes/max teaching, guarded money and native mail alternative, related tools. |
| Playerbots | Native roster, serial Class-based Party/Raid assembly, six role presets, editable quotas/member roles/Specs, existing-member preservation, Stop/recovery, observations and fixed/structured controls. |
| Team preparation | Explicit new-bots-only FastForward; exact native player GUID binding, preview/apply/status and native completion before the next recruit. Class, planned Spec, actual build, gear and AI readiness remain distinct. |
| Existing/world bots | Controlled-group scope uses fresh roster/identity; visible-world `who` is read-only. Linked account/random-bot/GTask/PMon/BG tools use actual native forms; server-log-only output is labelled. |
| FastForward | Existing character text input; account text input/Class dropdown for reservation; known/automatic role-Spec choices; direct Apply/Prepare, optional plan, native expiry, bounded account-level Status/Cancel/Forget recovery. |
| Dungeon Master | 13 commands, player travel/leave, live NPC creation/statistics/menu, separate GM/global/session/gear tools and own positive active-run builder guard. |
| Other modules | Five Treasure routes; current Instance Reset/VoA NPC menu. No fake UI for server-only hooks/rules. |
| Integrations | Optional native InspectData API3 read/inspect-queue handoff, separate native GS/GLS, optional native RaidCooldowns invite handoff. No foreign SavedVariables writes or task takeover. |
| UI/help | Player/GM and bot subviews, pooled visible controls/lazy native groups, scrolling/resizing/geometry, profile fonts and native input hierarchy, favorites/history/private response view; ten current manuals. |
| Own storage | Character-local schema1 settings, route-ID favorites/window, one unresolved Class recruitment recovery and own positive DM hint. Own account-level schema1 FF journal stores at most32 records and migrates legacy character jobs conservatively. Full responses/drafts/history/observations are RAM-only. Newer schemas remain read-only. |
| Public development | Source policy, license/branding, issue/PR templates, documentation, generated inputs, independent CI and verified alpha release workflow. |

See [feature evidence](../docs/FEATURE_COVERAGE.md), [testing](../TESTING.md) and [manuals](../docs/README.md).

Native constraints remain explicit:

- The native money-cap branch is defective. Other-player direct grants and the known self boundary are blocked; money-mail is available. The addon does not repair the server or claim atomic wallet updates.
- Native legacy FF `prep`/`prepfor` are disabled. Apply rebuilds its plan without expected-hash compare-and-swap. A reservation has no complete gear plan before first-login binding. Accepted/queued/reserved is not completed.
- Class recruitment is not proof of actual role, learned Spells, cooldowns, AI or encounter success. Template Specs are intent; observed native data retains its provenance and age. No universally optimal comp or unverified encounter support is advertised.
- NPC actions require an actual unchanged, open conversation. Global DM status is not personal session status. An observed active run remains guarded after temporary exit; unobserved activity is not a negative proof.
- Bot whisper replies lack a request ID. Unknown, stale, denied and partial data remain distinguishable; no fabricated empty roster or zero metric is used.
- Normal WoW reload/logout persists recovery; a crash before saving can lose it. Stop cancels unsent own work and cannot roll back server effects.

Native original-client loading, actual server/RBAC outcomes, first-login completion, combat/taint, font/caret/rendering and measured CPU/frame/heap/latency acceptance remain pending. The release gate therefore permits a numbered RC prerelease; offline source/installer and actual-peer tests do not stand in for those observations.

Native first-open check found an alpha1 error: an empty raw Button has no FontString until explicitly created/bound. Alpha2 fixes the producer and the inaccurate primitive fixture; the new regression checks empty buttons before styling and after reuse. Native retest of alpha2 is required; alpha1 is superseded.

Alpha3 fixes the alpha2 AceConfig group grammar error using valid native inline groups; native Registry/Dialog source tests now cover the actual producer and all page/locale rebuilds. Launcher creation is independent of options and has explicit display/location/dock status. The user starts and controls the client; no game launch/control is permitted unless explicitly handed over. Native acceptance remains pending user testing.

R9 implements [the FF/SELF plan](R9_FF_MANAGEMENT_SELF_HU.md): existing native permanent reservations and server list/status/history/Cancel/Retry/Restore, native capability flags, RAM-only server metadata, source-proven selected-Player SELF via secure click + existing guid proof. No server source/build/deployment change. The new FF audit contributes5 routes, bringing the current665 Core +49 module total to714. Source/ZIP and native-game evidence remain separate.

R10 implementation follows R10_NATIVE_FEEDBACK_REDESIGN_HU.md: automatic unified FF jobs, pre-action status, content-sized/scoped results, reviewed trainer acquisition batch, named DM profile and task workspaces. Source/installer/public-ZIP checks and native client acceptance remain distinct.

R11/R12 implements automatic native capability visibility and before-wire authorization, no role selector, PB inventory/detail plus exactly four basic actions, compact PB/DM access management, group-generation-bound DM coverage, reviewed deferred system JSON and an additive16-record private own operation journal. See [the implementation contract](R11_R12_IMPLEMENTATION_HU.md). Offline verification is recorded by the current source/ZIP CI evidence; native UI/server acceptance remains pending. Earlier alpha notes below/above are historical.

0.6.1-RC1: JSON string byte scan implemented; parser/limit/error/identity equivalence on both engines; native client/server acceptance pending. Original actions and transport unchanged.
