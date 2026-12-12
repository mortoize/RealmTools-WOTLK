<p align="center"><img src="docs/branding/realm-tools.svg" width="640" alt="Mortoize's Realm Tools"></p>

# Mortoize's Realm Tools

One modular ElvUI addon for original **WotLK 3.3.5a / build 12340**. Development **0.1.0-alpha2**: implementation milestone 2. Full GM coverage, automatic team building and native game acceptance remain unfinished.

The current implementation contains 39 reviewed actions, a single-flight AzerothCore transport, target checks, a pooled native ElvUI window, server-module discovery and integrated help. The full command index contains 665 core and 43 module registrations; indexed commands without reviewed forms cannot execute.

| Area | Implemented in alpha2 |
|---|---|
| GM | Manual Item lookup and ID/link input, give/remove; Level setter/delta; free Talent pool/reset; Profession Skill/max/all-ranks-and-recipes; self all-crafts; money delta with cap guards; revive/appear/summon/pinfo |
| Dungeon Master | All 12 reviewed native command routes, including own in/out, separate whole-run leave and named GM travel |
| Playerbots | Native roster, add/remove by name, addclass dropdown, explicit fresh-roster bot whispers; Party 5 / Raid 10 / Raid 25 local role preview |
| FastForward | Profiles, paired server role/Spec choices, verified existing-character preview and Apply; account input and Class dropdown for new-character reservation; persistent request IDs, manual Status, Cancel and local Forget |
| UI/help | Native ElvUI skins/profile fonts, gold sections, blue input focus/native caret; HU/EN operating text; ten-language manual in ElvUI configuration |

Install the `Mortoizes_RealmTools` folder from the installer ZIP next to **ElvUI** under `Interface/AddOns`. The repository source archive is a developer checkout. This task does not install into a game client or alter WTF.

1. `/mrealm` opens the window without server requests.
2. Press **Check server modules / Szervermodulok ellenőrzése**. Detection is read-only and manual.
3. Enter a real character name. Selected-target actions additionally require that player to be selected natively.
4. Search or choose an action, review mutations, then send. A transport completion is not proof of the game result.
5. `/mrealm help` opens the embedded ElvUI help. Full server responses have their own ElvUI configuration page. `/mrealm stop` cancels unsent work only.

Other entries: `/mrealm gm`, `/mrealm bots`, `/mrealm ff`, `/mrealm dm`, `/mrealm check`. Server permissions remain authoritative. Failed/denied detection remains unknown. No fake live roster, zero balance, Spec, run or empty-list result is inferred.

FastForward Apply requires a matching preview at most 30 seconds old. Reservations require native Administrator permission and wait for the first login of a new character of the chosen Class on the entered account; you create the character yourself. There is no full equipment preview before that login. Accepted/queued/reserved is not completed. The server rebuilds the plan at Apply: changed returned hashes are warnings after acceptance, not rollback or atomic preconditions. Request IDs and profile metadata survive reload; account names, commands and full responses stay in RAM. Check Status manually after a timeout; no mutation is retried automatically. Cancel requires a freshly observed queued/reserved job. Forget only removes the local record. Tracking is capped at 32 records with no silent eviction.

Tracking is written to this addon's SavedVariables table before sending, then saved by WoW during its normal reload/logout cycle. A client crash before that save can lose the local record; the addon cannot force a disk flush. Keep the shown request ID for recovery when needed.

**Known boundaries:** automatic Class-based team building, shared inspect/score/MRC handoff, the remaining GM forms, NPC gossip adapters and other module UIs are later milestones. Group previews preserve unknown roles. Money grants to other players and the known native cap defect are blocked. Only selected self grants strictly below the cap are allowed in this alpha. These limits are implementation status, not removals from the accepted plan.

[Manuals](docs/README.md) · [Implementation status](Planning/IMPLEMENTATION_STATUS.md) · [Testing](TESTING.md) · [Contributing](CONTRIBUTING.md) · [Support](SUPPORT.md) · [Buy me a coffee](https://buymeacoffee.com/mortoize)

Offline tests execute actual Lua 5.1 and two skin helpers from a hash-verified ElvUI installer against modelled client primitives. Native client, combat, font/caret, actual server response and performance acceptance remain pending. No measured native FPS/CPU claim is made.
